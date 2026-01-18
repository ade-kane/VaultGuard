# VaultGuard

A decentralized oracle network for scoring digital asset custody providers, assigning high-security reputation tokens based on on-chain proofs.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

VaultGuard is a Clarity smart contract deployed on the Stacks blockchain that implements a decentralized reputation system for digital asset custody providers. The protocol leverages a network of authorized oracles to submit on-chain proofs evaluating custody providers across multiple security dimensions. When providers achieve sufficient verification and meet the high-security threshold, they receive a non-fungible reputation token as proof of their security status.

## Features

### Decentralized Oracle Network
- Multiple authorized oracles can submit independent proof scores
- Consensus-based scoring requires minimum oracle confirmations (3 by default)
- Owner-managed oracle authorization system

### Multi-Dimensional Security Scoring
- **Audit Proofs**: Third-party security audit verification
- **Insurance Proofs**: Coverage and policy verification
- **Reserves Proofs**: Proof of reserves validation
- **Security Proofs**: Infrastructure and operational security assessment

### Reputation Token System
- Non-fungible tokens (NFTs) issued to high-security providers
- Tokens serve as on-chain proof of verified security status
- Token metadata includes score, issuance timestamp, and proof count

### Aggregated Scoring
- Scores aggregated per provider per proof type
- Final score calculated as weighted average across all proof types
- High-security threshold set at 80/100

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Token Standard | Non-Fungible Token (NFT) |
| Score Range | 0-100 |
| High-Security Threshold | 80 |
| Minimum Oracle Confirmations | 3 |

### Proof Types

| Type | Constant | Value |
|------|----------|-------|
| Audit | `PROOF-TYPE-AUDIT` | 1 |
| Insurance | `PROOF-TYPE-INSURANCE` | 2 |
| Reserves | `PROOF-TYPE-RESERVES` | 3 |
| Security | `PROOF-TYPE-SECURITY` | 4 |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `ERR-NOT-AUTHORIZED` | Caller is not authorized for this action |
| u101 | `ERR-ALREADY-ORACLE` | Address is already registered as an oracle |
| u102 | `ERR-NOT-ORACLE` | Address is not a registered oracle |
| u103 | `ERR-PROVIDER-NOT-FOUND` | Custody provider not found |
| u104 | `ERR-INVALID-SCORE` | Score outside valid range (0-100) |
| u105 | `ERR-PROOF-ALREADY-SUBMITTED` | Oracle already submitted this proof type |
| u106 | `ERR-PROVIDER-ALREADY-EXISTS` | Provider already registered |
| u107 | `ERR-INSUFFICIENT-PROOFS` | Not enough oracle confirmations |
| u108 | `ERR-TOKEN-NOT-FOUND` | Reputation token not found |
| u109 | `ERR-INVALID-PROOF-TYPE` | Invalid proof type specified |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/VaultGuard.git
cd VaultGuard
```

2. Install dependencies:
```bash
cd VaultGuard_contract
npm install
```

3. Verify the installation:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

## Usage Examples

### Registering an Oracle

Only the contract owner can add oracles to the network:

```clarity
(contract-call? .VaultGuard add-oracle 'ST1ORACLE1ADDRESS)
```

### Registering a Custody Provider

Register a new custody provider with a name:

```clarity
(contract-call? .VaultGuard register-provider 'ST1PROVIDERADDRESS "SecureCustody Inc")
```

### Submitting a Proof Score

Authorized oracles submit proof scores for registered providers:

```clarity
;; Submit an audit proof with score 85 and proof hash
(contract-call? .VaultGuard submit-proof
    'ST1PROVIDERADDRESS
    u1  ;; PROOF-TYPE-AUDIT
    u85
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef)
```

### Finalizing a Provider's Score

After sufficient oracle submissions, finalize the provider's score:

```clarity
(contract-call? .VaultGuard finalize-score 'ST1PROVIDERADDRESS)
```

### Querying Provider Information

```clarity
;; Get full provider details
(contract-call? .VaultGuard get-provider 'ST1PROVIDERADDRESS)

;; Check if provider has high-security status
(contract-call? .VaultGuard is-high-security-provider 'ST1PROVIDERADDRESS)

;; Get provider's current score
(contract-call? .VaultGuard get-provider-score 'ST1PROVIDERADDRESS)
```

### Querying Token Information

```clarity
;; Get token metadata
(contract-call? .VaultGuard get-token-info u0)

;; Get token owner
(contract-call? .VaultGuard get-owner u0)
```

## Contract Functions

### Administrative Functions

| Function | Access | Description |
|----------|--------|-------------|
| `transfer-ownership` | Owner | Transfer contract ownership to new principal |
| `add-oracle` | Owner | Add a new authorized oracle |
| `remove-oracle` | Owner | Remove an existing oracle |
| `register-provider` | Owner | Register a new custody provider |

### Oracle Functions

| Function | Access | Description |
|----------|--------|-------------|
| `submit-proof` | Oracle | Submit a proof score for a provider |

### Public Functions

| Function | Access | Description |
|----------|--------|-------------|
| `finalize-score` | Public | Finalize provider score and mint token if eligible |

### Read-Only Functions

| Function | Returns | Description |
|----------|---------|-------------|
| `get-contract-owner` | `principal` | Get current contract owner |
| `check-is-oracle` | `bool` | Check if address is authorized oracle |
| `get-provider` | `optional` | Get provider information |
| `get-proof-submission` | `optional` | Get specific proof submission details |
| `get-aggregated-score` | `optional` | Get aggregated score for proof type |
| `get-token-info` | `optional` | Get reputation token metadata |
| `get-owner` | `response` | Get NFT owner |
| `get-total-providers` | `uint` | Get total registered providers count |
| `get-total-oracles` | `uint` | Get total active oracles count |
| `get-high-security-threshold` | `uint` | Get high-security threshold (80) |
| `is-high-security-provider` | `bool` | Check provider's high-security status |
| `get-provider-score` | `optional uint` | Get provider's current score |
| `get-last-token-id` | `response` | Get the last minted token ID |

## Deployment Guide

### Local Development (Devnet)

1. Start the local Clarinet console:
```bash
cd VaultGuard_contract
clarinet console
```

2. The contract will be automatically deployed to the devnet environment.

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully

4. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

1. **Add Initial Oracles**: Register trusted oracle addresses
```clarity
(contract-call? .VaultGuard add-oracle 'SP1ORACLE1...)
(contract-call? .VaultGuard add-oracle 'SP1ORACLE2...)
(contract-call? .VaultGuard add-oracle 'SP1ORACLE3...)
```

2. **Register Custody Providers**: Add verified custody providers
```clarity
(contract-call? .VaultGuard register-provider 'SP1PROVIDER... "Provider Name")
```

## Security Notes

### Access Control
- Contract ownership is centralized; the owner can add/remove oracles and register providers
- Consider implementing a multi-sig or DAO governance for production deployments
- Oracle authorization should be carefully managed to maintain network integrity

### Oracle Security
- Minimum of 3 oracle confirmations required before score finalization
- Each oracle can only submit one proof per proof type per provider
- Proof hashes are stored on-chain for verification and auditability

### Score Integrity
- Scores are bounded between 0-100
- Once submitted, proofs cannot be modified or deleted
- Final scores are calculated as averages across all proof submissions

### Token Security
- Reputation tokens are non-transferable once minted (standard NFT)
- Token metadata is immutable once created
- High-security status requires score of 80 or above

### Best Practices
- Conduct thorough security audits before mainnet deployment
- Implement off-chain monitoring for oracle submissions
- Establish clear oracle selection and vetting procedures
- Consider implementing token revocation mechanisms for compromised providers
- Regular review of oracle network for potential collusion

### Known Limitations
- No mechanism to update provider scores after token minting
- No token burning or revocation functionality
- Oracles cannot update previously submitted proofs
- No slashing mechanism for malicious oracles

## License

This project is licensed under the MIT License - see the LICENSE file for details.
