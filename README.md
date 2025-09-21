# MarketplaceVendor

MarketplaceVendor is an address reputation system smart contract for marketplace seller trustworthiness scoring, built on the Stacks blockchain using Clarity.

## Overview

This smart contract provides a comprehensive vendor reputation system that tracks seller performance, customer feedback, and transaction history to generate trustworthiness scores. It enables marketplace platforms to assess vendor reliability based on historical data and customer ratings.

## Features

- **Vendor Registration**: Allow sellers to register as vendors in the marketplace
- **Transaction Recording**: Track all marketplace transactions with associated metadata
- **Customer Feedback System**: Enable buyers to rate and review vendor performance
- **Dynamic Reputation Scoring**: Automatically calculate reputation scores based on multiple factors
- **Trust Level Classification**: Categorize vendors into basic, verified, and trusted tiers
- **Admin Management**: Administrative controls for platform governance
- **Dispute Handling**: Mechanism for handling disputed transactions
- **Verification Levels**: Support for different vendor verification statuses

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v2
- **Epoch**: 2.5
- **Contract Version**: 1.0.0

### Key Data Structures

#### Vendor Profile
- Registration timestamp
- Total and successful transaction counts
- Transaction volume
- Reputation score (0-100)
- Active status
- Verification level

#### Transaction Records
- Vendor and buyer principals
- Transaction amount and timestamp
- Customer rating (1-5 stars)
- Written feedback (up to 500 characters)
- Dispute status

#### Reputation Scoring Algorithm
The reputation score is calculated using:
- **Success Rate (70% weight)**: Percentage of transactions rated 3+ stars
- **Volume Bonus (up to 20 points)**: Based on total transaction volume
- **Activity Bonus (up to 10 points)**: Based on transaction frequency

### Trust Levels
- **Trusted**: Reputation score >= 80
- **Verified**: Reputation score >= 60
- **Basic**: Reputation score < 60

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm for testing

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd MarketplaceVendor
```

2. Navigate to the contract directory:
```bash
cd MarketplaceVendor_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

## Usage Examples

### Vendor Registration

```clarity
;; Register as a vendor
(contract-call? .MarketplaceVendor register-vendor)
```

### Recording a Transaction

```clarity
;; Record a new transaction
(contract-call? .MarketplaceVendor record-transaction
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; vendor
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG  ;; buyer
  u1000                                        ;; amount
)
```

### Submitting Customer Feedback

```clarity
;; Submit rating and feedback for transaction
(contract-call? .MarketplaceVendor submit-feedback
  u1                          ;; transaction ID
  u5                          ;; rating (1-5)
  "Excellent service!"        ;; feedback
)
```

### Checking Vendor Information

```clarity
;; Get vendor profile
(contract-call? .MarketplaceVendor get-vendor-info
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get reputation score
(contract-call? .MarketplaceVendor get-reputation-score
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get trust level
(contract-call? .MarketplaceVendor get-trust-level
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions

### Public Functions

#### Vendor Management
- `register-vendor()` - Register as a new vendor
- `record-transaction(vendor, buyer, amount)` - Record a marketplace transaction
- `submit-feedback(tx-id, rating, feedback)` - Submit customer rating and feedback

#### Administrative Functions
- `add-admin(new-admin)` - Add new admin (admin only)
- `remove-admin(admin)` - Remove admin privileges (admin only)
- `update-verification-level(vendor, level)` - Update vendor verification status (admin only)
- `set-contract-active(active)` - Pause/unpause contract (admin only)
- `dispute-transaction(tx-id)` - Mark transaction as disputed (admin only)

### Read-Only Functions

#### Vendor Information
- `get-vendor-info(vendor)` - Retrieve complete vendor profile
- `get-reputation-score(vendor)` - Get current reputation score
- `get-trust-level(vendor)` - Get trust level classification
- `get-success-rate(vendor)` - Calculate vendor success rate
- `is-vendor-registered(vendor)` - Check if address is registered vendor

#### Transaction Data
- `get-transaction(tx-id)` - Retrieve transaction details
- `get-contract-status()` - Get contract statistics

#### Administrative
- `is-admin(user)` - Check admin status

### Error Codes

- `u100` - Owner only operation
- `u101` - Record not found
- `u102` - Invalid rating (must be 1-5)
- `u103` - Vendor not registered
- `u104` - Already rated this transaction
- `u105` - Invalid amount
- `u106` - Unauthorized operation
- `u107` - Contract inactive
- `u108` - Vendor already registered
- `u109` - Vendor inactive
- `u110` - Reputation update failed
- `u111` - Cannot remove contract owner

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```clarity
::deploy_contract MarketplaceVendor ./contracts/MarketplaceVendor.clar
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deployments apply -p testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`
2. Ensure thorough testing on testnet
3. Deploy using Clarinet:
```bash
clarinet deployments apply -p mainnet
```

## Security Considerations

### Access Controls
- Contract owner has administrative privileges
- Only buyers can rate their own transactions
- Vendors cannot self-rate
- Admin functions are protected

### Data Integrity
- Duplicate ratings are prevented
- Rating bounds are enforced (1-5)
- Transaction amounts must be positive
- Contract can be paused for emergency situations

### Best Practices
- Always verify vendor registration before transactions
- Monitor dispute rates for platform health
- Regular admin access audits
- Consider implementing time-based rating windows

## Testing

The project includes a test suite using Vitest and Clarinet SDK:

```bash
# Run all tests
npm test

# Run tests with coverage report
npm run test:report

# Watch mode for development
npm run test:watch
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## License

This project is licensed under the ISC License.

## Support

For questions, issues, or contributions, please open an issue on the project repository.