# Espresso Hyperlane Cross-Chain Synthetic Token System

## Project Overview

This is a cross-chain synthetic token system built on Espresso's Hyperlane infrastructure using the **Registry Pattern**. The system allows users to lock tokens on source chains and mint equivalent synthetic representations on Rari Testnet for unified trading.

## Architecture Overview

### Registry Pattern Implementation
- **TokenRegistry**: Central mapping authority for all cross-chain token relationships
- **SyntheticTokenFactory**: Deployment-only responsibilities (clean separation of concerns)
- **SyntheticTokenBridge**: Hyperlane-integrated bridge for cross-chain operations
- **SyntheticToken**: ERC20 tokens that delegate mapping logic to registry

### Synthetic Token System
- **Purpose**: Create unified trading tokens on Rari Testnet representing assets from multiple chains
- **Naming Convention**: GTX Synthetic tokens with `gs` prefix (e.g., `gsUSDC`, `gsWETH`, `gsWBTC`)
- **Mechanism**: Lock tokens on source chain → Hyperlane message → Mint synthetic tokens on Rari Testnet

## Deployment Architecture

### Chain-Specific Deployments

#### **Rari Testnet** (Trading Hub - Chain ID: 1918988905)
- **TokenRegistry**: Central mapping authority for all cross-chain relationships
- **SyntheticTokenFactory**: Deploys gsUSDC, gsWETH, gsWBTC synthetic tokens
- **SyntheticTokenBridge**: Hyperlane mailbox integration for cross-chain messaging
- **SyntheticTokens**: gsUSDC, gsWETH, gsWBTC (ERC20 tokens for trading)
- **Mailbox**: `0x393EE49dA6e6fB9Ab32dd21D05096071cc7d9358`

#### **Source Chains** (Original Asset Locations)

**Arbitrum Sepolia** (Chain ID: 421614)
- **MockERC20 Tokens**: WBTC (8 decimals), WETH (18 decimals), USDT (6 decimals)
- **SyntheticTokenBridge**: Locks original tokens, sends cross-chain messages
- **Mailbox**: `0x8DF6aDE95d25855ed0FB927ECD6a1D5Bb09d2145`

**Rise Sepolia** (Chain ID: 11155931)
- **MockERC20 Tokens**: WBTC, WETH, USDT
- **SyntheticTokenBridge**: Locks original tokens, sends cross-chain messages
- **Mailbox**: `0xD377bFbea110cDbc3D31EaFB146AE6fA5b3190E3`

**Appchain Testnet** (Chain ID: 4661)
- **MockERC20 Tokens**: WBTC, WETH, USDT
- **SyntheticTokenBridge**: Locks original tokens, sends cross-chain messages
- **Mailbox**: `0xc8d6B960CFe734452f2468A2E0a654C5C25Bb6b1`

### Key Components

1. **TokenRegistry Contract** (Rari Testnet Only)
   - Central authority for all cross-chain token mappings
   - Maps source tokens (e.g., WBTC on Arbitrum) to synthetic tokens (e.g., gsWBTC on Rari)
   - Handles decimal conversion between different token standards
   - Validates chain support via HelperTestnet integration

2. **SyntheticTokenFactory Contract** (Rari Testnet Only)
   - Simplified deployment-only responsibilities
   - Automatically registers new synthetic tokens in TokenRegistry
   - Maintains local token directory for UI convenience

3. **SyntheticTokenBridge Contract** (All Chains)
   - **On Source Chains**: Locks original tokens, sends mint messages to Rari
   - **On Rari Testnet**: Mints synthetic tokens, handles burn-and-unlock requests
   - Implements Hyperlane's `handle()` function for cross-chain message processing
   - Security: Only bridge (as registry owner) can mint synthetic tokens

4. **SyntheticToken Contract** (Rari Testnet Only)
   - ERC20 implementation with registry integration
   - Delegates all mapping logic to TokenRegistry
   - Standard `mint()` and `burn()` functions (ERC20 conventions)
   - Operations authorized by registry owner (bridge) only

## Cross-Chain Flow

### 1. Bridge From Source Chain → Rari Testnet (Lock & Mint)
```
User on Arbitrum Sepolia:
1. Calls bridge.lockAndMint(WBTC_address, amount, RARI_CHAIN_ID, recipient)
2. Bridge locks WBTC tokens on Arbitrum
3. Bridge sends Hyperlane message to Rari Testnet
4. Rari bridge receives message via handle()
5. Rari bridge mints gsWBTC to recipient on Rari Testnet
```

### 2. Bridge From Rari Testnet → Source Chain (Burn & Unlock)
```
User on Rari Testnet:
1. Calls bridge.burnAndUnlock(gsWBTC_address, amount, ARBITRUM_CHAIN_ID, recipient)
2. Bridge burns gsWBTC tokens on Rari
3. Bridge sends Hyperlane message to Arbitrum
4. Arbitrum bridge receives message via handle()
5. Arbitrum bridge unlocks original WBTC to recipient
```

### Decimal Handling Strategy

**Flexible Decimal Configuration:**
The synthetic token decimals are determined when deploying the SyntheticToken contract, and the TokenRegistry mappings must match the deployed token's actual decimals.

**Configuration Options:**
- **Option A - Match Source**: Deploy gsUSDT with 6 decimals (same as USDT)
- **Option B - Standardize**: Deploy gsUSDT with 18 decimals (normalized)

**TokenRegistry handles all conversions:**
- **Truncate**: Higher decimals → Lower decimals (divide by 10^diff)
- **Pad**: Lower decimals → Higher decimals (multiply by 10^diff)
- **Same**: No conversion needed (1:1)

**Example Configurations:**
```solidity
// Deploy synthetic token with chosen decimals
SyntheticToken gsUSDT = new SyntheticToken("GTX Synthetic USDT", "gsUSDT", 6); // or 18

// Configure TokenRegistry mapping to match deployed token
tokenRegistry.addTokenMapping(
    address(gsUSDT),    // synthetic token 
    ARBITRUM_CHAIN_ID,  // source chain
    USDT_ADDRESS,       // source token
    6,                  // sourceDecimals (USDT native)
    6,                  // syntheticDecimals (MUST match gsUSDT.decimals())
    "USDT"
);
```

**Key Rule**: `tokenMapping.syntheticDecimals == SyntheticToken(syntheticToken).decimals()`

## Development Status

### ✅ Completed Components
- [x] **Registry Pattern Architecture**
  - [x] TokenRegistry contract for centralized mappings
  - [x] SyntheticTokenFactory with deployment-only focus
  - [x] SyntheticToken with registry integration
  - [x] SyntheticTokenBridge with Hyperlane mailbox integration
- [x] **Mock Token System**
  - [x] MockERC20 contract with public minting
  - [x] Deployment scripts for all testnets
  - [x] Makefile commands for deployment and minting
- [x] **Cross-Chain Infrastructure**
  - [x] HelperTestnet for chain configuration
  - [x] Hyperlane message handling
  - [x] Decimal conversion utilities
  - [x] Security features (replay protection, ownership controls)

### 🚧 Ready for Deployment
- [ ] Deploy mock tokens on source chains
- [ ] Deploy registry + factory on Rari Testnet
- [ ] Create synthetic token mappings
- [ ] Deploy bridges on all chains
- [ ] Test cross-chain flows

## Usage Commands

### Mock Token Deployment
```bash
# Deploy mock tokens to all testnets
make deploy-mock-tokens-all

# Deploy to specific networks
make deploy-mock-tokens-rari
make deploy-mock-tokens-appchain
make deploy-mock-tokens-arbitrum
make deploy-mock-tokens-rise

# Mint tokens for testing (requires token addresses in .env)
make mint-tokens-rari
make faucet-tokens network=arbitrum_sepolia
```

### Core System Deployment
```bash
# Deploy main contracts to Rari testnet
make deploy-rari          # Deploy registry + factory + bridge

# Deploy bridges to source chains
make deploy-appchain      # Deploy bridge to Appchain testnet
make deploy-bridge network=arbitrum_sepolia

# Development
make compile              # Compile contracts
make test                 # Run tests
make format               # Format code
```

## Environment Variables

```bash
# Required
PRIVATE_KEY=your_private_key

# Mock Token Addresses (after deployment)
WBTC_ADDRESS=deployed_wbtc_address
WETH_ADDRESS=deployed_weth_address
USDT_ADDRESS=deployed_usdt_address

# Contract Addresses (after deployment)
TOKEN_REGISTRY=deployed_registry_address
SYNTHETIC_FACTORY=deployed_factory_address
BRIDGE_RARI=deployed_bridge_address_on_rari
BRIDGE_ARBITRUM=deployed_bridge_address_on_arbitrum
```

## Deployment Flow

### 1. Deploy Mock Tokens (Source Chains)
```bash
# Deploy WBTC, WETH, USDT on source chains
make deploy-mock-tokens-arbitrum
make deploy-mock-tokens-rise
make deploy-mock-tokens-appchain
```

### 2. Deploy Core System (Rari Testnet)
```bash
# Deploy registry, factory, and synthetic tokens
make deploy-rari
```

### 3. Setup Token Mappings
```bash
# Add mappings between source tokens and synthetic tokens
# (Via registry contract calls - scripts to be added)
```

### 4. Deploy Bridges (All Chains)
```bash
# Deploy bridges on source chains
make deploy-bridge network=arbitrum_sepolia
make deploy-bridge network=rise_sepolia
make deploy-bridge network=appchain_testnet
```

### 5. Test Cross-Chain Flows
```bash
# Test locking tokens and minting synthetics
# (Integration tests to be added)
```

## Vision

Create a unified trading platform where users can:

### **Multi-Chain Asset Aggregation**
1. **Lock tokens** on source chains (Arbitrum, Rise, Appchain)
2. **Receive synthetic tokens** on Rari Testnet trading hub
3. **Trade with unified liquidity** - all assets become gsTokens on Rari
4. **Redeem back to any source chain** - full cross-chain flexibility

### **Key Benefits**
- ✅ **Unified Liquidity**: All cross-chain assets tradeable as gsTokens on Rari
- ✅ **Registry Pattern**: Gas-efficient, scalable mapping architecture
- ✅ **Decimal Standardization**: Automatic conversion between token standards
- ✅ **Hyperlane Security**: Decentralized cross-chain message verification
- ✅ **Modular Design**: Easy to add new chains and tokens

### **Real-World Example**
```
Alice holds WBTC on Arbitrum Sepolia:
1. Alice locks 0.1 WBTC on Arbitrum → receives 0.1 gsWBTC on Rari
2. Alice trades gsWBTC for gsUSDT on Rari (unified DEX)
3. Alice bridges gsUSDT back → unlocks USDT on Rise Sepolia
4. Result: Cross-chain swap Arbitrum WBTC → Rise USDT via Rari hub
```

This **eliminates fragmented liquidity** across chains and provides a **seamless multi-chain trading experience** powered by Espresso's Hyperlane infrastructure and the Registry Pattern architecture.