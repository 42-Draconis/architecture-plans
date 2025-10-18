# Architecture Plans

An IP registry smart contract for architectural design ownership and building plan licensing on the Stacks blockchain.

## Overview

Architecture Plans is a decentralized smart contract that enables architects and designers to register their architectural designs, establish ownership rights, and license their building plans to third parties. The contract provides a transparent, immutable record of intellectual property rights and facilitates secure licensing transactions on the blockchain.

## Features

- **Design Registration**: Register architectural plans with metadata stored on-chain and design files on IPFS
- **Ownership Tracking**: Immutable record of design ownership with transfer capabilities
- **Licensing System**: Purchase and manage time-bound licenses for building plans
- **License Management**: Licensors can revoke licenses when necessary
- **Plan Status Control**: Owners can activate/deactivate plans for licensing
- **Payment Processing**: Automated STX payments from licensees to plan owners
- **Ownership Verification**: Query functions to verify plan ownership and license validity

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 2
- **Epoch**: 2.5
- **Contract Name**: architecture-plans
- **Version**: 1.0.0

### Data Structures

The contract maintains four primary data maps:

1. **architectural-plans**: Stores plan details including owner, title, description, IPFS hash, registration date, license price, and active status
2. **plan-licenses**: Records issued licenses with plan ID, licensee/licensor addresses, dates, fees, and validity status
3. **owner-plans**: Tracks the relationship between owners and their registered plans
4. **licensee-plans**: Maps licensees to their acquired licenses

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for testnet/mainnet deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd architecture-plans
```

2. Navigate to the contract directory:
```bash
cd architecture-plans_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the installation:
```bash
clarinet check
```

## Usage Examples

### Register a New Architectural Plan

```clarity
(contract-call? .architecture-plans register-plan
    "Modern Villa Design"
    u"Contemporary 3-bedroom villa with sustainable features"
    "QmX7Z8K9L0M1N2O3P4Q5R6S7T8U9V0W1X2Y3Z4A5B6C7D"
    u1000000)
;; Returns: (ok u1) - the new plan ID
```

### Update Plan Details

```clarity
(contract-call? .architecture-plans update-plan
    u1
    "Modern Villa Design v2"
    u"Updated design with improved energy efficiency"
    u1200000)
;; Returns: (ok true)
```

### Purchase a License

```clarity
(contract-call? .architecture-plans purchase-license
    u1      ;; plan-id
    u52560) ;; duration in blocks (approximately 1 year)
;; Returns: (ok u1) - the new license ID
;; Transfers license fee in STX to the plan owner
```

### Transfer Plan Ownership

```clarity
(contract-call? .architecture-plans transfer-plan
    u1
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns: (ok true)
```

### Deactivate a Plan

```clarity
(contract-call? .architecture-plans deactivate-plan u1)
;; Returns: (ok true)
```

### Revoke a License

```clarity
(contract-call? .architecture-plans revoke-license u1)
;; Returns: (ok true)
```

### Query Plan Details

```clarity
(contract-call? .architecture-plans get-plan u1)
;; Returns plan information including owner, title, description, IPFS hash, etc.
```

### Check License Validity

```clarity
(contract-call? .architecture-plans is-license-valid u1)
;; Returns: (ok true) if license is active and not expired
```

### Verify Plan Ownership

```clarity
(contract-call? .architecture-plans is-plan-owner
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    u1)
;; Returns: true if the address owns the plan
```

## Contract Functions Documentation

### Public Functions

#### register-plan
Registers a new architectural plan in the registry.

**Parameters:**
- `title` (string-ascii 100): Plan title
- `description` (string-utf8 500): Detailed description
- `ipfs-hash` (string-ascii 64): IPFS hash for design files
- `license-price` (uint): Price in microSTX for licensing

**Returns:** `(ok uint)` - New plan ID

**Errors:**
- `err-invalid-price (u106)`: License price must be greater than 0

#### update-plan
Updates an existing plan's details (owner only).

**Parameters:**
- `plan-id` (uint): ID of the plan to update
- `title` (string-ascii 100): New title
- `description` (string-utf8 500): New description
- `license-price` (uint): New license price

**Returns:** `(ok true)`

**Errors:**
- `err-not-found (u101)`: Plan does not exist
- `err-unauthorized (u103)`: Caller is not the plan owner
- `err-invalid-price (u106)`: License price must be greater than 0

#### deactivate-plan
Deactivates a plan, preventing new licenses (owner only).

**Parameters:**
- `plan-id` (uint): ID of the plan to deactivate

**Returns:** `(ok true)`

**Errors:**
- `err-not-found (u101)`: Plan does not exist
- `err-unauthorized (u103)`: Caller is not the plan owner

#### reactivate-plan
Reactivates a previously deactivated plan (owner only).

**Parameters:**
- `plan-id` (uint): ID of the plan to reactivate

**Returns:** `(ok true)`

**Errors:**
- `err-not-found (u101)`: Plan does not exist
- `err-unauthorized (u103)`: Caller is not the plan owner

#### purchase-license
Purchases a time-bound license for a building plan.

**Parameters:**
- `plan-id` (uint): ID of the plan to license
- `duration` (uint): License duration in blocks

**Returns:** `(ok uint)` - New license ID

**Errors:**
- `err-not-found (u101)`: Plan does not exist
- `err-invalid-license (u104)`: Plan is not active

**Note:** Automatically transfers the license fee in STX to the plan owner.

#### revoke-license
Revokes an active license (licensor only).

**Parameters:**
- `license-id` (uint): ID of the license to revoke

**Returns:** `(ok true)`

**Errors:**
- `err-not-found (u101)`: License does not exist
- `err-unauthorized (u103)`: Caller is not the licensor

#### transfer-plan
Transfers plan ownership to a new address (owner only).

**Parameters:**
- `plan-id` (uint): ID of the plan to transfer
- `new-owner` (principal): Address of the new owner

**Returns:** `(ok true)`

**Errors:**
- `err-not-found (u101)`: Plan does not exist
- `err-unauthorized (u103)`: Caller is not the plan owner

### Read-Only Functions

#### get-plan
Retrieves complete details of an architectural plan.

**Parameters:**
- `plan-id` (uint): Plan identifier

**Returns:** `(ok (optional {...}))` - Plan data or none

#### get-license
Retrieves complete details of a license.

**Parameters:**
- `license-id` (uint): License identifier

**Returns:** `(ok (optional {...}))` - License data or none

#### is-plan-owner
Checks if an address owns a specific plan.

**Parameters:**
- `owner` (principal): Address to check
- `plan-id` (uint): Plan identifier

**Returns:** `bool` - True if owner, false otherwise

#### has-license
Checks if an address holds a specific license.

**Parameters:**
- `licensee` (principal): Address to check
- `license-id` (uint): License identifier

**Returns:** `bool` - True if licensee holds the license

#### is-license-valid
Verifies if a license is currently valid (active and not expired).

**Parameters:**
- `license-id` (uint): License identifier

**Returns:** `(ok bool)` or error

**Errors:**
- `err-not-found (u101)`: License does not exist

#### get-plan-id-nonce
Returns the current plan ID counter.

**Returns:** `(ok uint)` - Current nonce value

#### get-license-id-nonce
Returns the current license ID counter.

**Returns:** `(ok uint)` - Current nonce value

#### get-contract-owner
Returns the contract owner's address.

**Returns:** `(ok principal)` - Contract owner address

## Deployment Guide

### Local Development (Devnet)

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy and interact with the contract in the REPL.

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

3. Generate deployment plan:
```bash
clarinet deployments generate --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Review and test thoroughly on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

**Warning**: Mainnet deployment is irreversible. Ensure comprehensive testing.

## Testing

Run the test suite:
```bash
clarinet test
```

Check contract syntax and analysis:
```bash
clarinet check
```

## Security Notes

### Important Considerations

1. **Immutable Ownership Records**: Once a plan is registered, the registration date and initial IPFS hash cannot be changed. Only title, description, and license price can be updated.

2. **License Transfers**: Licenses are bound to the original licensee and cannot be transferred between addresses.

3. **Payment Security**: License purchases use `stx-transfer?` which atomically transfers STX. If the transfer fails, the entire transaction reverts.

4. **Block Height Dependencies**: License expiry is based on block height, not real-world time. Approximately:
   - 144 blocks = 1 day
   - 52,560 blocks = 1 year

5. **No Refunds**: The contract does not include refund mechanisms. License purchases are final.

6. **Owner Authority**: Plan owners have full control over their plans, including the ability to deactivate or transfer ownership. Licensees should be aware that plan deactivation does not invalidate existing licenses.

7. **License Revocation**: Licensors can revoke licenses at any time. Consider implementing escrow or dispute resolution mechanisms off-chain for commercial use.

### Best Practices

- Store comprehensive design files on IPFS and only reference the hash on-chain
- Use descriptive titles and detailed descriptions for discoverability
- Set reasonable license prices and durations
- Regularly verify license validity before use
- Maintain off-chain records of licensing agreements for legal purposes
- Consider legal frameworks in your jurisdiction regarding digital IP rights

### Error Codes

- `u100` - Owner only operation
- `u101` - Resource not found
- `u102` - Resource already exists
- `u103` - Unauthorized operation
- `u104` - Invalid license
- `u105` - License expired
- `u106` - Invalid price (must be > 0)

## License Duration Reference

Common license durations in blocks (Stacks averages ~10 minute block times):

- 1 day: ~144 blocks
- 1 week: ~1,008 blocks
- 1 month: ~4,320 blocks
- 6 months: ~25,920 blocks
- 1 year: ~52,560 blocks
- 5 years: ~262,800 blocks

## Contributing

Contributions are welcome. Please ensure:

1. All tests pass with `clarinet test`
2. Code follows Clarity best practices
3. Documentation is updated for new features
4. Security implications are considered and documented

## Support

For issues, questions, or contributions, please refer to the project repository.

## Disclaimer

This smart contract is provided as-is. Users should conduct their own security audits and legal review before deploying to mainnet or using for commercial purposes. The contract creators assume no liability for any losses or damages resulting from the use of this contract.
