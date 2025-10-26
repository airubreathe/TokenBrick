# TokenBrick

A decentralized platform for fractional ownership of real-world assets through non-fungible tokens (NFTs) on the Stacks blockchain. TokenBrick enables asset tokenization by issuing NFTs that represent equity shares with dividend distribution rights, making real estate and other high-value assets accessible to a broader range of investors.

## Overview

TokenBrick transforms traditional asset ownership by allowing asset owners to fractionate their holdings into equity shares represented as NFTs. Each NFT represents a specific share of a real-world asset and entitles the holder to proportional dividend distributions. This creates liquidity for traditionally illiquid assets while maintaining transparent ownership and revenue distribution on the blockchain.

## Features

- **Asset Tokenization**: Create digital representations of real-world assets with configurable share quantities and valuations
- **Fractional Ownership**: Divide high-value assets into multiple shares, enabling broader investor participation
- **NFT-Based Shares**: Each share is represented as a unique NFT that can be transferred and traded
- **Dividend Distribution**: Asset owners can distribute profits to shareholders proportionally
- **Automated Claims**: Shareholders can claim their dividends directly through smart contract functions
- **Ownership Tracking**: Transparent on-chain tracking of all shares and their current owners
- **Asset Management**: Asset owners can manage share issuance and control asset status
- **Distribution Tracking**: Built-in system to prevent double-claiming of dividends across multiple distributions

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Clarity Version**: 3
- **Contract Version**: 1.0.0

### Core Components

#### NFT Standard
The contract implements a custom NFT trait with the following capabilities:
- Token ID management
- Token URI support (metadata)
- Ownership queries
- Transfer functionality

#### Data Structures

**Assets**
Each asset contains:
- Name (string-ascii 50)
- Description (string-ascii 500)
- Total shares available
- Shares issued
- Value per share (in micro-STX)
- Owner principal
- Active status
- Creation block height

**Token Details**
Each token tracks:
- Associated asset ID
- Share number
- Minting block height

**Dividend Information**
Per asset tracking of:
- Total dividends distributed
- Dividends per share
- Last distribution block height

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime and development tool
- [Node.js](https://nodejs.org/) (v16 or higher) - For running tests
- [Stacks Wallet](https://www.hiro.so/wallet) - For mainnet deployment and interaction

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd TokenBrick
```

2. Navigate to the contract directory:
```bash
cd TokenBrick_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify installation:
```bash
clarinet --version
```

## Usage Examples

### Creating an Asset

Asset creation is restricted to the contract owner. Each asset represents a real-world property or item.

```clarity
(contract-call? .TokenBrick create-asset
    "Downtown Office Building"
    "Premium commercial property in central business district"
    u1000  ;; total shares
    u5000000  ;; value per share in micro-STX (5 STX)
)
```

### Minting Share NFTs

Asset owners can mint individual share NFTs and distribute them to investors:

```clarity
(contract-call? .TokenBrick mint-share
    u1  ;; asset-id
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; recipient principal
)
```

### Transferring Shares

NFT holders can transfer their shares to other principals:

```clarity
(contract-call? .TokenBrick transfer
    u1  ;; token-id
    tx-sender  ;; sender (must be caller)
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG  ;; recipient
)
```

### Distributing Dividends

Asset owners distribute profits to all shareholders:

```clarity
(contract-call? .TokenBrick distribute-dividends
    u1  ;; asset-id
    u10000000  ;; total amount in micro-STX (10 STX)
)
```

### Claiming Dividends

Shareholders claim their proportional share of distributed dividends:

```clarity
(contract-call? .TokenBrick claim-dividends
    u1  ;; token-id
)
```

## Contract Functions Documentation

### Public Functions

#### create-asset
```clarity
(create-asset (name (string-ascii 50)) (description (string-ascii 500)) (total-shares uint) (value-per-share uint))
```
Creates a new asset for tokenization.
- **Access**: Contract owner only
- **Parameters**:
  - `name`: Asset name (max 50 characters)
  - `description`: Detailed description (max 500 characters)
  - `total-shares`: Maximum number of shares to be issued
  - `value-per-share`: Price per share in micro-STX
- **Returns**: Asset ID
- **Errors**:
  - `u100`: Not contract owner
  - `u104`: Invalid share count
  - `u108`: Invalid price

#### mint-share
```clarity
(mint-share (asset-id uint) (recipient principal))
```
Mints a new share NFT for a specific asset.
- **Access**: Asset owner only
- **Parameters**:
  - `asset-id`: ID of the asset
  - `recipient`: Principal to receive the NFT
- **Returns**: Token ID
- **Errors**:
  - `u100`: Not asset owner
  - `u102`: Asset not found
  - `u104`: Exceeds total shares
  - `u107`: Asset not active

#### transfer
```clarity
(transfer (token-id uint) (sender principal) (recipient principal))
```
Transfers a share NFT to another principal.
- **Access**: Token owner only
- **Parameters**:
  - `token-id`: ID of the token to transfer
  - `sender`: Current owner (must be tx-sender)
  - `recipient`: New owner
- **Returns**: Boolean success
- **Errors**:
  - `u101`: Not token owner

#### distribute-dividends
```clarity
(distribute-dividends (asset-id uint) (amount uint))
```
Distributes dividends to all shareholders of an asset.
- **Access**: Asset owner only
- **Parameters**:
  - `asset-id`: ID of the asset
  - `amount`: Total dividend amount in micro-STX
- **Returns**: Distribution ID and dividends per share
- **Errors**:
  - `u100`: Not asset owner
  - `u102`: Asset not found
  - `u104`: No shares issued
  - `u108`: Invalid amount

#### claim-dividends
```clarity
(claim-dividends (token-id uint))
```
Claims dividends for a specific token.
- **Access**: Token owner only
- **Parameters**:
  - `token-id`: ID of the token
- **Returns**: Transaction result
- **Errors**:
  - `u101`: Not token owner
  - `u102`: Asset not found
  - `u105`: No dividends available
  - `u106`: Already claimed for current distribution

#### toggle-asset-status
```clarity
(toggle-asset-status (asset-id uint))
```
Activates or deactivates an asset.
- **Access**: Asset owner only
- **Parameters**:
  - `asset-id`: ID of the asset
- **Returns**: Boolean success
- **Errors**:
  - `u100`: Not asset owner
  - `u102`: Asset not found

### Read-Only Functions

#### get-asset
```clarity
(get-asset (asset-id uint))
```
Retrieves complete information about an asset.

#### get-token-info
```clarity
(get-token-info (token-id uint))
```
Retrieves details about a specific token.

#### get-dividend-info
```clarity
(get-dividend-info (asset-id uint))
```
Retrieves dividend information for an asset.

#### has-claimed-dividends
```clarity
(has-claimed-dividends (token-id uint) (distribution-id uint))
```
Checks if a token has claimed dividends for a specific distribution.

#### get-distribution-id
```clarity
(get-distribution-id (asset-id uint))
```
Returns the current distribution ID for an asset.

#### get-last-token-id
```clarity
(get-last-token-id)
```
Returns the ID of the most recently minted token.

#### get-last-asset-id
```clarity
(get-last-asset-id)
```
Returns the ID of the most recently created asset.

#### get-owner
```clarity
(get-owner (token-id uint))
```
Returns the owner of a specific token.

#### get-token-uri
```clarity
(get-token-uri (token-id uint))
```
Returns the token URI (currently returns none, placeholder for future metadata).

## Testing

### Run Tests
```bash
npm test
```

### Run Tests with Coverage
```bash
npm run test:report
```

### Watch Mode
```bash
npm run test:watch
```

### Manual Testing with Clarinet Console
```bash
clarinet console
```

Example console commands:
```clarity
;; Create an asset
(contract-call? .TokenBrick create-asset "Test Asset" "Description" u100 u1000000)

;; Mint a share
(contract-call? .TokenBrick mint-share u1 tx-sender)

;; Check asset info
(contract-call? .TokenBrick get-asset u1)
```

## Deployment Guide

### Local Development (Devnet)

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy and interact with the contract in the REPL environment.

### Testnet Deployment

1. Configure testnet settings in `TokenBrick_contract/settings/Testnet.toml`

2. Check the deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `TokenBrick_contract/settings/Mainnet.toml`

2. Verify contract thoroughly on testnet first

3. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Review the deployment plan carefully

5. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

**Warning**: Mainnet deployments are irreversible. Ensure thorough testing on testnet before deploying to mainnet.

## Security Notes

### Access Control
- **Contract Owner**: Only the contract deployer can create new assets
- **Asset Owners**: Only asset creators can mint shares and distribute dividends
- **Token Owners**: Only NFT holders can transfer their tokens and claim dividends

### Important Considerations

1. **Immutability**: Smart contracts on Stacks are immutable once deployed. Ensure thorough testing before mainnet deployment.

2. **Dividend Distribution**: The contract uses integer division for calculating dividends per share, which may result in minor rounding. Remainder amounts stay in the contract.

3. **Double-Claim Prevention**: The contract tracks claims per distribution to prevent shareholders from claiming the same distribution multiple times.

4. **Share Limits**: Once total shares are defined for an asset, this limit cannot be exceeded. Plan share allocation carefully.

5. **STX Transfers**: Dividend distributions require the asset owner to transfer STX to the contract, which then distributes to shareholders during claims.

6. **Active Status**: Inactive assets cannot mint new shares but existing shares remain transferable and can still claim dividends.

### Best Practices

- Always verify asset details before minting shares
- Test dividend calculations with small amounts first
- Keep track of distribution IDs to monitor claim status
- Implement frontend validation to prevent invalid inputs
- Monitor contract balance to ensure sufficient STX for dividend claims
- Document off-chain asset verification processes
- Establish legal frameworks for real-world asset representation

### Known Limitations

- Token URI functionality is currently a placeholder (returns none)
- No built-in mechanism for fractional STX amounts in dividend distribution
- Asset metadata is limited to on-chain storage constraints
- No automated dividend distribution (shareholders must claim manually)

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Caller is not the required owner |
| u101 | err-not-token-owner | Caller is not the token owner |
| u102 | err-asset-not-found | Asset does not exist |
| u103 | err-asset-already-exists | Asset ID already in use |
| u104 | err-invalid-share | Invalid share configuration |
| u105 | err-insufficient-dividends | No dividends available to claim |
| u106 | err-already-claimed | Dividends already claimed for this distribution |
| u107 | err-asset-not-active | Asset is not active |
| u108 | err-invalid-price | Invalid price or amount |
| u109 | err-transfer-failed | Transfer operation failed |

## Project Structure

```
TokenBrick/
├── README.md
└── TokenBrick_contract/
    ├── contracts/
    │   └── TokenBrick.clar          # Main smart contract
    ├── settings/
    │   ├── Devnet.toml              # Devnet configuration
    │   ├── Testnet.toml             # Testnet configuration
    │   └── Mainnet.toml             # Mainnet configuration
    ├── Clarinet.toml                # Project configuration
    ├── package.json                 # Node.js dependencies
    └── tsconfig.json                # TypeScript configuration
```

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with a clear description

## License

[Specify your license here]

## Support

For questions, issues, or support:
- Open an issue in the GitHub repository
- Review the Clarity documentation: https://docs.stacks.co/clarity
- Join the Stacks community: https://discord.gg/stacks

## Disclaimer

This smart contract is provided as-is. Users should conduct their own security audits and legal reviews before deploying to mainnet or using for production purposes. Real-world asset tokenization may be subject to securities regulations and other legal requirements in your jurisdiction. Consult with legal professionals before implementing this system for actual asset tokenization.
