;; Hodlr - Bitcoin Savings & Investment Tool
;; A smart contract for automated Bitcoin savings with stacking rewards

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-locked (err u105))
(define-constant err-unauthorized (err u106))

;; Data Variables
(define-data-var total-savings-pools uint u0)
(define-data-var platform-fee-percentage uint u100) ;; 1% = 100 basis points

;; Data Maps
(define-map savings-goals
  { user: principal }
  {
    goal-name: (string-ascii 50),
    target-amount: uint,
    current-amount: uint,
    recurring-amount: uint,
    frequency: uint, ;; blocks between deposits
    last-deposit-block: uint,
    created-at: uint,
    is-active: bool,
    auto-stack: bool
  }
)

(define-map user-balances
  { user: principal }
  { 
    total-deposited: uint,
    total-withdrawn: uint,
    stacking-rewards: uint
  }
)

(define-map deposit-history
  { user: principal, deposit-id: uint }
  {
    amount: uint,
    block-height: uint,
    deposit-type: (string-ascii 20) ;; "manual", "recurring", "reward"
  }
)

(define-map user-deposit-count
  { user: principal }
  { count: uint }
)

;; Read-only functions
(define-read-only (get-savings-goal (user principal))
  (map-get? savings-goals { user: user })
)

(define-read-only (get-user-balance (user principal))
  (default-to 
    { total-deposited: u0, total-withdrawn: u0, stacking-rewards: u0 }
    (map-get? user-balances { user: user })
  )
)

(define-read-only (get-deposit-history (user principal) (deposit-id uint))
  (map-get? deposit-history { user: user, deposit-id: deposit-id })
)

(define-read-only (get-platform-fee)
  (var-get platform-fee-percentage)
)

(define-read-only (calculate-progress (user principal))
  (let (
    (goal (unwrap! (get-savings-goal user) (err err-not-found)))
  )
    (ok {
      progress-percentage: (/ (* (get current-amount goal) u10000) (get target-amount goal)),
      remaining: (- (get target-amount goal) (get current-amount goal))
    })
  )
)

(define-read-only (get-user-deposit-count (user principal))
  (default-to 
    { count: u0 }
    (map-get? user-deposit-count { user: user })
  )
)

(define-read-only (get-current-block-height)
  stacks-block-height
)

;; Public functions
(define-public (create-savings-goal 
  (goal-name (string-ascii 50))
  (target-amount uint)
  (recurring-amount uint)
  (frequency uint)
  (auto-stack bool)
)
  (let (
    (existing-goal (get-savings-goal tx-sender))
    (current-block stacks-block-height)
  )
    (asserts! (is-none existing-goal) err-already-exists)
    (asserts! (> target-amount u0) err-invalid-amount)
    
    (map-set savings-goals
      { user: tx-sender }
      {
        goal-name: goal-name,
        target-amount: target-amount,
        current-amount: u0,
        recurring-amount: recurring-amount,
        frequency: frequency,
        last-deposit-block: current-block,
        created-at: current-block,
        is-active: true,
        auto-stack: auto-stack
      }
    )
    
    (var-set total-savings-pools (+ (var-get total-savings-pools) u1))
    (ok true)
  )
)

(define-public (deposit (amount uint))
  (let (
    (goal (unwrap! (get-savings-goal tx-sender) err-not-found))
    (balance (get-user-balance tx-sender))
    (deposit-count (get count (get-user-deposit-count tx-sender)))
    (current-block stacks-block-height)
  )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (get is-active goal) err-locked)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update savings goal
    (map-set savings-goals
      { user: tx-sender }
      (merge goal {
        current-amount: (+ (get current-amount goal) amount),
        last-deposit-block: current-block
      })
    )
    
    ;; Update user balance
    (map-set user-balances
      { user: tx-sender }
      (merge balance {
        total-deposited: (+ (get total-deposited balance) amount)
      })
    )
    
    ;; Record deposit history
    (map-set deposit-history
      { user: tx-sender, deposit-id: deposit-count }
      {
        amount: amount,
        block-height: current-block,
        deposit-type: "manual"
      }
    )
    
    ;; Increment deposit count
    (map-set user-deposit-count
      { user: tx-sender }
      { count: (+ deposit-count u1) }
    )
    
    (ok true)
  )
)

(define-public (withdraw (amount uint))
  (let (
    (goal (unwrap! (get-savings-goal tx-sender) err-not-found))
    (balance (get-user-balance tx-sender))
    (fee (/ (* amount (var-get platform-fee-percentage)) u10000))
    (withdrawal-amount (- amount fee))
  )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= (get current-amount goal) amount) err-insufficient-balance)
    
    ;; Transfer STX from contract to user (minus fee)
    (try! (as-contract (stx-transfer? withdrawal-amount tx-sender tx-sender)))
    
    ;; Update savings goal
    (map-set savings-goals
      { user: tx-sender }
      (merge goal {
        current-amount: (- (get current-amount goal) amount)
      })
    )
    
    ;; Update user balance
    (map-set user-balances
      { user: tx-sender }
      (merge balance {
        total-withdrawn: (+ (get total-withdrawn balance) amount)
      })
    )
    
    (ok withdrawal-amount)
  )
)

(define-public (update-goal (new-target uint))
  (let (
    (goal (unwrap! (get-savings-goal tx-sender) err-not-found))
  )
    (asserts! (> new-target u0) err-invalid-amount)
    
    (map-set savings-goals
      { user: tx-sender }
      (merge goal { target-amount: new-target })
    )
    (ok true)
  )
)

(define-public (toggle-goal-status)
  (let (
    (goal (unwrap! (get-savings-goal tx-sender) err-not-found))
  )
    (map-set savings-goals
      { user: tx-sender }
      (merge goal { is-active: (not (get is-active goal)) })
    )
    (ok (not (get is-active goal)))
  )
)

(define-public (add-stacking-reward (user principal) (reward-amount uint))
  (let (
    (goal (unwrap! (get-savings-goal user) err-not-found))
    (balance (get-user-balance user))
    (deposit-count (get count (get-user-deposit-count user)))
    (current-block stacks-block-height)
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> reward-amount u0) err-invalid-amount)
    
    ;; Update savings goal
    (map-set savings-goals
      { user: user }
      (merge goal {
        current-amount: (+ (get current-amount goal) reward-amount)
      })
    )
    
    ;; Update user balance with rewards
    (map-set user-balances
      { user: user }
      (merge balance {
        stacking-rewards: (+ (get stacking-rewards balance) reward-amount)
      })
    )
    
    ;; Record as reward deposit
    (map-set deposit-history
      { user: user, deposit-id: deposit-count }
      {
        amount: reward-amount,
        block-height: current-block,
        deposit-type: "reward"
      }
    )
    
    (map-set user-deposit-count
      { user: user }
      { count: (+ deposit-count u1) }
    )
    
    (ok true)
  )
)

;; Admin functions
(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u1000) err-invalid-amount) ;; Max 10%
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)