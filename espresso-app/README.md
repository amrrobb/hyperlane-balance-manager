# GTX Cross-Chain Synthetic Token System

A cross-chain synthetic token system built on Espresso's Hyperlane infrastructure using GTX trading architecture. The system allows users to lock tokens on source chains and mint equivalent synthetic representations on the Host chain (Rari) for unified trading.

## Architecture

### Host Chain (Rari Testnet)
- **BalanceManager**: Core trading account manager with authorized operators
- **TokenRegistry**: Manages token mappings and metadata
- **SyntheticTokenFactory**: Deploys synthetic tokens
- **Synthetic Tokens**: gsUSDT, gsWETH, gsWBTC representing locked assets

### Source Chains (Arbitrum, Rise, Appchain)
- **ChainBalanceManager**: Manages token locking and cross-chain messaging
- **Mock Tokens**: USDT, WETH, WBTC for testing

## Quick Start

### 1. Prerequisites

```bash
# Install dependencies
forge install

# Set up environment variables
cp .env.example .env
# Edit .env with your PRIVATE_KEY
```

### 2. Deploy GTX Architecture

```bash
# Step 1: Deploy Host Chain (Rari) - Deploy first to get synthetic token addresses
make deploy-gtx-rari

# Step 2: Deploy Source Chains  
make deploy-gtx-arbitrum
make deploy-gtx-rise
make deploy-gtx-appchain
```

### 3. Configure Cross-Chain Integration

After all deployments, configure the complete cross-chain system:

```bash
# For each source chain, set environment variables and run:
CHAIN_BALANCE_MANAGER=0x123... \
DESTINATION_BALANCE_MANAGER=0x456... \
TOKEN_REGISTRY=0x789... \
USDT_ADDR=0xabc... WETH_ADDR=0xdef... WBTC_ADDR=0x111... \
GS_USDT_ADDR=0x222... GS_WETH_ADDR=0x333... GS_WBTC_ADDR=0x444... \
DESTINATION_DOMAIN=1918988905 \
make configure-cross-chain NETWORK=arbitrum_sepolia

# Repeat for Rise and Appchain with their respective addresses
```

### 4. Update Contract Addresses

Store deployed addresses in TypeScript file:

```bash
# Example: Update BalanceManager address on Rari
make update-address CHAIN=1918988905 CONTRACT=BalanceManager ADDRESS=0x123...
```

### 5. Test Cross-Chain Functionality

```bash
make test-gtx
```

## Network Configuration

### Rari Testnet (Host Chain)
- **Chain ID**: 1918988905
- **RPC**: https://rari.caff.testnet.espresso.network
- **Mailbox**: 0x393EE49dA6e6fB9Ab32dd21D05096071cc7d9358

### Arbitrum Sepolia
- **Chain ID**: 421614
- **Mailbox**: 0x8DF6aDE95d25855ed0FB927ECD6a1D5Bb09d2145

### Rise Sepolia
- **Chain ID**: 11155931
- **Mailbox**: 0xD377bFbea110cDbc3D31EaFB146AE6fA5b3190E3

### Appchain Testnet
- **Chain ID**: 4661
- **Mailbox**: 0xc8d6B960CFe734452f2468A2E0a654C5C25Bb6b1

## Contract Interactions

### 1. Lock Tokens on Source Chain

```solidity
// On Arbitrum/Rise/Appchain
// First approve tokens
IERC20(sourceToken).approve(chainBalanceManager, amount);

// Lock and bridge to synthetic
chainBalanceManager.bridgeToSynthetic(sourceToken, amount);
```

### 2. Trade on Host Chain (Rari)

```solidity
// Check synthetic token balance
uint256 balance = balanceManager.balanceOf(user, tokenId);

// Authorize DEX operator
balanceManager.authorizeOperator(dexAddress, true);

// DEX can now manage locked balances for trading
balanceManager.lockBalance(user, operator, tokenId, amount);
balanceManager.unlockBalance(user, operator, tokenId, amount);
```

### 3. Withdraw to Source Chain

```solidity
// On Rari (Host chain)
balanceManager.requestWithdraw(
    syntheticToken,
    amount,
    targetChain,
    recipient
);
```

## TypeScript Integration

### Import Contract Addresses

```typescript
import { deployedContracts, getContractAddress, CHAIN_IDS } from './deployed-contracts';

// Get BalanceManager address on Rari
const balanceManagerAddress = getContractAddress(
  CHAIN_IDS.RARI_TESTNET,
  'BalanceManager'
);
```

### Generate ABIs

```bash
# Compile contracts to generate ABIs
make compile

# ABIs are available in out/ directory
# Copy to your frontend as needed
```

## Testing

### Unit Tests

```bash
# Run all tests
make test

# Run specific test file
forge test --match-path test/unit/BalanceManager.t.sol
```

### Integration Tests

```bash
# Test cross-chain functionality (requires deployed contracts)
make test-gtx

# Fork testing
make fork
```

## Deployment Scripts

### Available Scripts

- `DeployRari.s.sol`: Deploys Host chain contracts
- `DeploySourceChain.s.sol`: Deploys source chain contracts
- `UpdateDeployedContracts.js`: Updates TypeScript address file

### Manual Deployment

```bash
# Rari Host chain
forge script script/DeployRari.s.sol:DeployRari \
  --rpc-url rari_testnet \
  --private-key $PRIVATE_KEY \
  --broadcast

# Source chains
CHAIN_ID=421614 forge script script/DeploySourceChain.s.sol:DeploySourceChain \
  --rpc-url arbitrum_sepolia \
  --private-key $PRIVATE_KEY \
  --broadcast
```

## Security Features

### Replay Protection
- Automatic nonce increment prevents message replay attacks
- Unique messageId generation for each cross-chain transaction

### Access Control
- Owner-only functions for critical operations
- Authorized operator pattern for DEX integration
- Token whitelist in BalanceManager

### Decimal Handling
- Automatic decimal conversion for cross-chain compatibility
- Preserves precision when bridging between different decimal systems

## Troubleshooting

### Common Issues

1. **"Type address is not implicitly convertible to expected type uint256"**
   - Ensure token is registered in BalanceManager: `balanceManager.addToken(tokenAddress)`

2. **"Identifier not found: BridgeMessage"**
   - Use updated message structures: `DepositNotification`, `WithdrawMessage`

3. **"Only mailbox can call handle"**
   - Ensure cross-chain messages are sent through proper Hyperlane flow

### Debug Commands

```bash
# Check contract state
forge script script/Debug.s.sol --rpc-url rari_testnet

# View transaction details
cast tx <transaction_hash> --rpc-url rari_testnet
```

## Development Commands

```bash
# Compile contracts
make compile

# Format code
make format

# Lint code
make lint

# Start local chain
make chain

# View all available commands
make help
```

## Complete Deployment Example

Here's a complete example of deploying and configuring the GTX system:

```bash
# 1. Deploy Rari (Host Chain)
make deploy-gtx-rari
# Note the addresses: BalanceManager=0x456..., gsUSDT=0x222..., etc.

# 2. Deploy Arbitrum (Source Chain)  
make deploy-gtx-arbitrum
# Note the addresses: ChainBalanceManager=0x123..., USDT=0xabc..., etc.

# 3. Configure Cross-Chain Integration
CHAIN_BALANCE_MANAGER=0x123456... \
DESTINATION_BALANCE_MANAGER=0x456789... \
TOKEN_REGISTRY=0x789abc... \
USDT_ADDR=0xabcdef... \
WETH_ADDR=0xdef123... \
WBTC_ADDR=0x111222... \
GS_USDT_ADDR=0x222333... \
GS_WETH_ADDR=0x333444... \
GS_WBTC_ADDR=0x444555... \
DESTINATION_DOMAIN=1918988905 \
make configure-cross-chain NETWORK=arbitrum_sepolia

# 4. Test the bridge
# Users can now call:
# chainBalanceManager.bridgeToSynthetic(usdtAddress, amount)
```

## Architecture Decisions

### Why GTX Pattern?
- **Unified Liquidity**: All trading happens on Host chain (Rari)
- **Gas Efficiency**: Token ID mapping reduces storage costs
- **Security**: Authorized operators enable sophisticated trading strategies
- **Scalability**: Easy to add new source chains and tokens

### Why Pool-Based Tracking?
- **Capital Efficiency**: Eliminates the double token problem
- **Simplified Redemption**: Users can withdraw any amount up to their locked balance
- **DEX Integration**: Operators can manage complex trading strategies

## Legacy Counter Application

The original Counter example is still available for reference:

1. User triggers "increment" on Rari (source chain)
2. Hyperlane relays message to Appchain
3. Counter increments on Appchain (destination chain)

Use `make deploy-rari` and `make send-message` for Counter functionality.

## Contributing

1. Follow existing code patterns
2. Add tests for new features
3. Update documentation
4. Run linting and formatting before committing

## License

UNLICENSED - This is a testnet implementation for Espresso's Hyperlane infrastructure.
