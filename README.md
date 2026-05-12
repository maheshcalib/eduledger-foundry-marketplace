# EduLedgerNFT

An audit-style ERC721 academic material marketplace built with Foundry.

The platform allows creators to mint academic materials as NFTs and sell them through a peer-to-peer marketplace with automatic platform fee distribution.

---

# Features

- ERC721 academic material NFTs
- Auto-incrementing token IDs
- Marketplace listing management
- Exact CELO payment validation
- Automatic platform fee distribution
- Creator royalty payout
- Comprehensive custom errors
- Coverage-focused Foundry test suite
- Celo Sepolia deployment support
- Audit-style NatSpec documentation

---

# Architecture

## Minting

Creators can mint academic materials as NFTs.

Each mint:
- creates ERC721 NFT
- stores metadata URI
- creates marketplace listing
- stores creator address
- stores listing price

---

## Listing Management

NFT owners can:
- update listing prices
- manage unsold listings

Restrictions:
- only current owner can update
- sold listings cannot be updated
- zero price not allowed

---

## Purchasing

Buyers can purchase NFTs using CELO.

Purchase flow:
1. Validate token
2. Validate exact payment
3. Prevent self-purchase
4. Calculate platform fee
5. Transfer fee to contract owner
6. Transfer remaining amount to creator
7. Transfer NFT ownership
8. Mark listing as sold

---

# Tech Stack

- Solidity `0.8.24`
- Foundry
- OpenZeppelin Contracts
- Forge Standard Library

---

# Project Structure

```text
.
├── src
│   ├── EduLedgerNFT.sol
│   └── libraries
│       └── EduLedgerErrors.sol
│
├── test
│   ├── EduLedgerNFT.t.sol
│   └── RejectEtherReceiver.sol
│
├── script
│   └── DeployEduLedgerNFT.s.sol
│
├── foundry.toml
├── remappings.txt
└── README.md
```

---

# Installation

## Clone Repository

```bash
git clone <your-repo-url>
cd eduledger-foundry-audit
```

---

## Install Dependencies

```bash
git init
forge install OpenZeppelin/openzeppelin-contracts
forge install foundry-rs/forge-std
```

---

# Environment Setup

Create `.env`

```env
PRIVATE_KEY=0xYOUR_PRIVATE_KEY
CELO_RPC_URL=https://forno.celo-sepolia.celo-testnet.org
```

Load environment variables:

```bash
source .env
```

---

# Build

```bash
forge build
```

---

# Run Tests

```bash
forge test -vvv
```

---

# Coverage

```bash
forge coverage
```

---

# Formatting

```bash
forge fmt
```

---

# Deployment

## Deploy to Celo Sepolia

```bash
forge script script/DeployEduLedgerNFT.s.sol:DeployEduLedgerNFT \
--rpc-url https://forno.celo-sepolia.celo-testnet.org \
--broadcast \
-vvv
```

---

# Deployment Result

## Network

Celo Sepolia Testnet

## Contract

EduLedgerNFT

## Contract Address

```text
0xb39A6434D68e0eA8712824Ee58531Aee3610c64a
```

## Transaction Hash

```text
0xbc70354899b160689588631bd191e4157564a798b8ce06a3a8bb1d11220ca49c
```

## Block Number

```text
25283722
```

## Deployment Cost

```text
0.081744950001634899 CELO
```

---

# CeloScan Explorer

https://sepolia.celoscan.io/address/0xb39A6434D68e0eA8712824Ee58531Aee3610c64a

---

# Test Coverage

The test suite covers:

- minting flow
- token ownership
- token URI storage
- auto-increment token IDs
- listing updates
- exact payment validation
- self-purchase prevention
- already sold prevention
- invalid token handling
- platform fee distribution
- creator payout distribution
- payout failure branches
- edge cases
- custom error reverts
- sold state validation

Coverage includes:
- success paths
- revert paths
- branch coverage
- payment failure scenarios

---

# Security Considerations

- Uses custom errors for gas efficiency
- Uses CELO exact-payment validation
- Prevents self-purchase
- Prevents duplicate purchases
- Uses low-level call for secure transfers
- Handles payout transfer failures
- Validates token existence
- Uses audit-style contract structure
- Includes NatSpec documentation

---

# Commands

## Build

```bash
forge build
```

## Test

```bash
forge test -vvv
```

## Coverage

```bash
forge coverage
```

## Format

```bash
forge fmt
```

## Clean

```bash
forge clean
```

---

# Author

Maheshwaran

```