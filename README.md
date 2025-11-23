# DeFiScore

A comprehensive DeFi reputation and risk scoring system built on the Stacks blockchain using Clarity smart contracts. DeFiScore tracks protocol interaction history, liquidation events, and borrower default patterns to compute dynamic risk scores for DeFi participants.

## Overview

DeFiScore provides a transparent, on-chain reputation system that enables DeFi protocols to assess user creditworthiness and risk levels. The contract maintains comprehensive user profiles, tracking both positive behaviors (successful repayments, protocol interactions) and negative events (liquidations, defaults) to generate dynamic risk scores ranging from 0 to 1000.

## Features

- **User Reputation Tracking**: Comprehensive profiles storing interaction history, repayment records, and risk events
- **Dynamic Risk Scoring**: Real-time score calculation based on user behavior with configurable penalties and bonuses
- **Protocol Registry**: Whitelist system for authorized DeFi protocols to report user activities
- **Liquidation Recording**: Track and penalize liquidation events with detailed collateral and amount information
- **Default Management**: Record default events with resolution mechanism for partial score recovery
- **Risk Tier Classification**: Automatic categorization of users into risk tiers (low, medium, high, very-high)
- **Event History**: Detailed logs of all interactions, liquidations, and defaults for audit purposes
- **Granular Access Control**: Protocol-level permissions ensuring only registered protocols can report events

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 3
- **Contract Version**: 1.0.0
- **Epoch**: Latest

### Risk Scoring Parameters

- **Initial Score**: 500 (assigned upon user registration)
- **Score Range**: 0 - 1000
- **Liquidation Penalty**: -50 points
- **Default Penalty**: -100 points
- **Repayment Bonus**: +10 points
- **Interaction Bonus**: +5 points
- **Default Resolution Bonus**: +50 points (50% recovery)

### Risk Tiers

| Score Range | Risk Tier |
|-------------|-----------|
| 800 - 1000  | Low Risk |
| 600 - 799   | Medium Risk |
| 400 - 599   | High Risk |
| 0 - 399     | Very High Risk |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- Node.js (v14 or higher)
- Git

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd DeFiScore
```

2. Navigate to the contract directory:
```bash
cd DeFiScore_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run Clarinet console:
```bash
clarinet console
```

## Usage Examples

### Register a New User

Users must register before their activities can be tracked:

```clarity
(contract-call? .DeFiScore register-user)
```

### Register a DeFi Protocol (Contract Owner Only)

```clarity
(contract-call? .DeFiScore register-protocol
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    "Lending Protocol Alpha")
```

### Record a Protocol Interaction

```clarity
(contract-call? .DeFiScore record-interaction
    'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    "borrow"
    u100000000)
```

### Record a Successful Repayment

```clarity
(contract-call? .DeFiScore record-repayment
    'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    u100000000)
```

### Record a Liquidation Event

```clarity
(contract-call? .DeFiScore record-liquidation
    'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    u50000000
    u60000000)
```

### Record a Default Event

```clarity
(contract-call? .DeFiScore record-default
    'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    u75000000)
```

### Resolve a Default

```clarity
(contract-call? .DeFiScore resolve-default
    'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5
    u0)
```

### Query User Profile

```clarity
(contract-call? .DeFiScore get-user-profile
    'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5)
```

### Get Reputation Score

```clarity
(contract-call? .DeFiScore get-reputation-score
    'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5)
```

### Get Risk Tier

```clarity
(contract-call? .DeFiScore get-risk-tier
    'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5)
```

## Contract Functions Documentation

### Public Functions

#### User Management

**`register-user`**
- Registers a new user profile with initial score of 500
- Can only be called once per principal
- Returns: `(ok true)` on success

**`get-user-profile (user principal)`**
- Retrieves complete user profile including scores, counts, and timestamps
- Returns: User profile tuple or none

**`get-reputation-score (user principal)`**
- Gets the current reputation score for a user
- Returns: `uint` value between 0-1000

**`is-user-registered (user principal)`**
- Checks if a user has registered
- Returns: `bool`

#### Protocol Management

**`register-protocol (protocol principal) (name string-ascii)`**
- Registers a new DeFi protocol (owner only)
- Parameters:
  - `protocol`: Principal address of the protocol
  - `name`: Protocol name (max 50 characters)
- Returns: `(ok true)` on success

**`update-protocol-status (protocol principal) (is-active bool)`**
- Activates or deactivates a protocol (owner only)
- Returns: `(ok true)` on success

**`get-protocol-info (protocol principal)`**
- Retrieves protocol registration details
- Returns: Protocol data tuple or none

**`is-protocol-active (protocol principal)`**
- Checks if a protocol is registered and active
- Returns: `bool`

#### Activity Recording

**`record-interaction (user principal) (protocol principal) (interaction-type string-ascii) (amount uint)`**
- Records a protocol interaction and awards +5 reputation points
- Parameters:
  - `user`: User principal
  - `protocol`: Protocol principal (must be registered and active)
  - `interaction-type`: Type of interaction (e.g., "borrow", "lend", "swap")
  - `amount`: Transaction amount in base units
- Returns: Interaction ID

**`record-repayment (user principal) (protocol principal) (amount uint)`**
- Records successful loan repayment and awards +10 reputation points
- Returns: `(ok true)` on success

**`record-liquidation (user principal) (protocol principal) (liquidated-amount uint) (collateral-seized uint)`**
- Records liquidation event and applies -50 reputation penalty
- Parameters:
  - `liquidated-amount`: Amount liquidated
  - `collateral-seized`: Collateral taken
- Returns: Liquidation ID

**`record-default (user principal) (protocol principal) (defaulted-amount uint)`**
- Records default event and applies -100 reputation penalty
- Returns: Default ID

**`resolve-default (user principal) (default-id uint)`**
- Marks a default as resolved and awards +50 reputation points
- Can only be called once per default
- Returns: `(ok true)` on success

#### Querying Event History

**`get-interaction (user principal) (interaction-id uint)`**
- Retrieves specific interaction details
- Returns: Interaction record tuple

**`get-liquidation (user principal) (liquidation-id uint)`**
- Retrieves liquidation event details
- Returns: Liquidation event tuple

**`get-default (user principal) (default-id uint)`**
- Retrieves default event details
- Returns: Default event tuple

**`get-user-interaction-count (user principal)`**
- Gets total number of recorded interactions
- Returns: `uint`

**`get-user-liquidation-count (user principal)`**
- Gets total number of liquidations
- Returns: `uint`

**`get-user-default-count (user principal)`**
- Gets total number of defaults
- Returns: `uint`

#### Statistics

**`get-risk-tier (user principal)`**
- Calculates risk tier based on current score
- Returns: String ("low-risk", "medium-risk", "high-risk", "very-high-risk")

**`get-total-users`**
- Returns total number of registered users
- Returns: `uint`

**`get-total-protocols`**
- Returns total number of registered protocols
- Returns: `uint`

### Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks permission for this action |
| u101 | ERR-USER-NOT-FOUND | User profile does not exist |
| u102 | ERR-INVALID-AMOUNT | Amount must be greater than zero |
| u103 | ERR-INVALID-SCORE | Score calculation error |
| u104 | ERR-PROTOCOL-NOT-REGISTERED | Protocol not found in registry |
| u105 | ERR-ALREADY-REGISTERED | User or protocol already registered |

## Deployment Guide

### Local Deployment (Clarinet)

1. Check contract syntax:
```bash
clarinet check
```

2. Run tests:
```bash
clarinet test
```

3. Deploy to local devnet:
```bash
clarinet integrate
```

### Testnet Deployment

1. Configure your deployment settings in `Clarinet.toml`:
```toml
[network]
name = "testnet"
node_rpc_address = "https://api.testnet.hiro.so"
```

2. Deploy the contract:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Update network configuration:
```toml
[network]
name = "mainnet"
node_rpc_address = "https://api.hiro.so"
```

2. Deploy with caution:
```bash
clarinet deploy --mainnet
```

3. Verify deployment:
```bash
clarinet console --mainnet
```

## Testing

Run the test suite:

```bash
clarinet test
```

The test suite covers:
- User registration and profile management
- Protocol registration and authorization
- Interaction recording and score updates
- Liquidation event handling
- Default recording and resolution
- Score boundary conditions
- Access control validation
- Risk tier calculations

## Security Notes

### Access Control

- **Contract Owner Privileges**: Only the contract deployer can register and manage protocols
- **Protocol Authorization**: Only registered and active protocols can record user events
- **User Self-Registration**: Any principal can create their own profile
- **Immutable Events**: Once recorded, events cannot be deleted or modified (except default resolution)

### Best Practices

1. **Protocol Vetting**: Thoroughly audit protocols before registration to prevent malicious score manipulation
2. **Amount Validation**: All monetary amounts are validated to be greater than zero
3. **Score Boundaries**: Scores are capped between 0 and 1000 to prevent overflow
4. **Event Integrity**: Each event type has unique IDs preventing overwrites
5. **Double Registration Prevention**: Users and protocols cannot register multiple times

### Known Limitations

- **No Score Decay**: Scores do not decrease over time due to inactivity
- **No Historical Score Tracking**: Only current score is stored, not historical values
- **Single Owner Model**: Contract has a single owner with protocol management privileges
- **No Dispute Mechanism**: Events cannot be contested or removed once recorded
- **Off-Chain Data**: Contract relies on protocols to accurately report events

### Recommendations for Integration

1. **Multi-Signature Protocol Registration**: Consider using a multi-sig wallet as contract owner
2. **Governance Integration**: Implement DAO-based protocol approval for production use
3. **Score Weighting**: Adjust penalty/bonus constants based on real-world testing
4. **Time-Based Scoring**: Consider implementing score decay for inactive users
5. **Oracle Integration**: Validate large transactions with price oracles
6. **Event Verification**: Implement cross-protocol verification for critical events

## Data Structures

### User Profile

```clarity
{
    reputation-score: uint,        // Current score (0-1000)
    total-interactions: uint,      // Total protocol interactions
    successful-repayments: uint,   // Number of successful repayments
    liquidation-count: uint,       // Number of liquidations
    default-count: uint,           // Number of defaults
    total-borrowed: uint,          // Cumulative borrowed amount
    total-repaid: uint,            // Cumulative repaid amount
    last-updated: uint,            // Block height of last update
    registered-at: uint            // Registration block height
}
```

### Protocol Data

```clarity
{
    name: string-ascii,            // Protocol name
    registered-at: uint,           // Registration block height
    total-interactions: uint,      // Total interactions recorded
    is-active: bool                // Active status
}
```

### Interaction Record

```clarity
{
    protocol: principal,           // Protocol principal
    interaction-type: string-ascii, // Type (e.g., "borrow", "lend")
    amount: uint,                  // Transaction amount
    timestamp: uint,               // Block height
    success: bool                  // Success status
}
```

### Liquidation Event

```clarity
{
    protocol: principal,           // Protocol where liquidation occurred
    liquidated-amount: uint,       // Amount liquidated
    collateral-seized: uint,       // Collateral taken
    timestamp: uint                // Block height
}
```

### Default Event

```clarity
{
    protocol: principal,           // Protocol where default occurred
    defaulted-amount: uint,        // Amount defaulted
    timestamp: uint,               // Block height
    resolved: bool                 // Resolution status
}
```

## License

This project is provided as-is for educational and commercial use. Please review the LICENSE file for full terms.

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with detailed description

## Support

For issues, questions, or contributions:
- Open an issue on GitHub
- Review existing documentation
- Check test files for usage examples

## Roadmap

Future enhancements under consideration:

- Time-weighted reputation scoring
- Multi-tier governance system
- Cross-chain reputation bridges
- Advanced risk analytics
- Dispute resolution mechanism
- Score delegation for institutional accounts
- Integration with major DeFi protocols on Stacks
