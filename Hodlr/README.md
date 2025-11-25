# Hodlr 🚀

> Bitcoin Savings & Investment Tool on Stacks

Hodlr is a smart contract-powered savings platform that helps you build Bitcoin wealth through automated savings, goal tracking, and stacking rewards integration.

## Features

- **📊 Savings Goals**: Set personalized Bitcoin savings targets
- **💰 Automated Deposits**: Configure recurring contributions at your preferred frequency
- **🎯 Progress Tracking**: Monitor your journey toward financial goals in real-time
- **⚡ Stacking Integration**: Automatically participate in Stacking to earn BTC rewards
- **📈 Reward Tracking**: Keep track of all stacking rewards earned
- **🔒 Secure**: Built on Clarity smart contracts with Bitcoin settlement
- **📜 Complete History**: Full transparency of all deposits and withdrawals

## How It Works

1. **Create a Savings Goal**: Define your target amount, goal name, and recurring deposit settings
2. **Make Deposits**: Contribute STX manually or set up automatic recurring deposits
3. **Earn Rewards**: Opt-in to auto-stacking to earn Bitcoin rewards on your savings
4. **Track Progress**: Monitor your savings growth and progress percentage
5. **Withdraw**: Access your funds anytime with a minimal platform fee

## Smart Contract Functions

### User Functions

#### `create-savings-goal`
Create a new savings goal with customizable parameters.
```clarity
(create-savings-goal 
  "Emergency Fund"     ;; goal-name
  u1000000000          ;; target-amount (in microSTX)
  u50000000            ;; recurring-amount
  u144                 ;; frequency (blocks)
  true                 ;; auto-stack
)
```

#### `deposit`
Make a manual deposit to your savings goal.
```clarity
(deposit u100000000) ;; amount in microSTX
```

#### `withdraw`
Withdraw funds from your savings (subject to platform fee).
```clarity
(withdraw u50000000) ;; amount in microSTX
```

#### `update-goal`
Update your savings target.
```clarity
(update-goal u2000000000) ;; new target amount
```

#### `toggle-goal-status`
Pause or resume your savings goal.
```clarity
(toggle-goal-status)
```

### Read-Only Functions

#### `get-savings-goal`
Retrieve savings goal details for a user.
```clarity
(get-savings-goal 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### `get-user-balance`
Get complete balance information including deposits, withdrawals, and rewards.
```clarity
(get-user-balance 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### `calculate-progress`
Calculate savings progress percentage.
```clarity
(calculate-progress 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### `get-deposit-history`
View individual deposit records.
```clarity
(get-deposit-history 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u0)
```

## Contract Architecture

### Data Structures

- **savings-goals**: User savings goal configurations and current state
- **user-balances**: Aggregated deposit, withdrawal, and reward tracking
- **deposit-history**: Detailed record of all deposits with timestamps
- **user-deposit-count**: Counter for deposit history indexing

### Fee Structure

- Platform fee: 1% (100 basis points) on withdrawals
- Configurable by contract owner (max 10%)

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity and Stacks blockchain

### Installation

```bash
# Clone the repository
git clone https://github.com/LinusCHE/hodlr.git

# Navigate to project directory
cd hodlr

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Deployment

```bash
# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Usage Example

```clarity
;; 1. Create a savings goal for a new car
(contract-call? .hodlr create-savings-goal 
  "New Car Fund"
  u5000000000      ;; 5000 STX target
  u100000000       ;; 100 STX per deposit
  u1008            ;; Weekly (approximately)
  true             ;; Enable auto-stacking
)

;; 2. Make initial deposit
(contract-call? .hodlr deposit u500000000) ;; 500 STX

;; 3. Check progress
(contract-call? .hodlr calculate-progress tx-sender)
;; Returns: { progress-percentage: u1000, remaining: u4500000000 }

;; 4. View balance
(contract-call? .hodlr get-user-balance tx-sender)
```

## Security Considerations

- Smart contract has been written following Clarity best practices
- All funds held in contract can only be withdrawn by depositors
- Platform fee is capped at 10% maximum
- **Audit Status**: Not yet audited - use at your own risk

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request
