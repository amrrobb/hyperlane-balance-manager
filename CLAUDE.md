# Espresso Hyperlane Cross-Chain Synthetic Token System

## Project Overview

This is a cross-chain synthetic token system built on Espresso's Hyperlane infrastructure using **GTX trading architecture**. The system allows users to lock tokens on source chains and mint equivalent synthetic representations on the Host chain (Rari) for unified trading with advanced DEX integration.

## Architecture Overview

### GTX Trading Architecture
- **BalanceManager**: Host chain trading account manager with authorized operators
- **ChainBalanceManager**: Source chain vault contracts for token locking
- **TokenRegistry**: Central mapping authority for all cross-chain token relationships
- **SyntheticTokenFactory**: Deploys synthetic tokens for trading
- **Automatic Nonce System**: Prevents replay attacks and double spending

### GTX Synthetic Token System
- **Purpose**: Create unified trading tokens on Host chain (Rari) representing assets from multiple chains
- **Naming Convention**: GTX Synthetic tokens with `gs` prefix (e.g., `gsUSDT`, `gsWETH`, `gsWBTC`)
- **Mechanism**: Lock tokens on source chain → Cross-chain message → Credit to BalanceManager account
- **Trading**: DEX operators manage user balances through authorized operator pattern

## Deployment Architecture

### Chain-Specific Deployments

#### **Rari Testnet** (Host Chain - Chain ID: 1918988905)
- **BalanceManager**: Core GTX trading account manager with authorized operators
- **TokenRegistry**: Central mapping authority for all cross-chain relationships
- **SyntheticTokenFactory**: Deploys gsUSDT, gsWETH, gsWBTC synthetic tokens
- **SyntheticTokens**: gsUSDT, gsWETH, gsWBTC (ERC20 tokens representing locked assets)
- **HelperTestnet**: Chain configuration and mailbox registry
- **Mailbox**: `0x393EE49dA6e6fB9Ab32dd21D05096071cc7d9358`

#### **Source Chains** (Original Asset Locations)

**Arbitrum Sepolia** (Chain ID: 421614)
- **ChainBalanceManager**: Vault contract for locking tokens and cross-chain messaging
- **MockERC20 Tokens**: WBTC (8 decimals), WETH (18 decimals), USDT (6 decimals)
- **Mailbox**: `0x8DF6aDE95d25855ed0FB927ECD6a1D5Bb09d2145`

**Rise Sepolia** (Chain ID: 11155931)
- **ChainBalanceManager**: Vault contract for locking tokens and cross-chain messaging
- **MockERC20 Tokens**: WBTC, WETH, USDT
- **Mailbox**: `0xD377bFbea110cDbc3D31EaFB146AE6fA5b3190E3`

**Appchain Testnet** (Chain ID: 4661)
- **ChainBalanceManager**: Vault contract for locking tokens and cross-chain messaging
- **MockERC20 Tokens**: WBTC, WETH, USDT
- **Mailbox**: `0xc8d6B960CFe734452f2468A2E0a654C5C25Bb6b1`

### Key Components

1. **BalanceManager Contract** (Host Chain - Rari Testnet)
   - **Core GTX Trading Manager**: Manages user trading accounts with synthetic tokens
   - **Gas-Efficient Storage**: Maps users and tokens to unique token IDs
   - **Key Features:**
     - `balanceOf[user][tokenId]` - User synthetic token balances
     - `lockedBalanceOf[user][operator][tokenId]` - Locked balances for active orders
     - `authorizedOperators[operator]` - DEX contracts, routers, trading bots
     - `tokenToId[syntheticToken]` - Address to ID mapping for storage efficiency
     - `userNonces[user]` - Automatic nonce increment for replay protection
   - **Trading Functions:** `lockBalance()`, `unlockBalance()`, `transferBetweenUsers()`
   - **Cross-Chain:** Receives `DepositNotification`, sends `WithdrawMessage`

2. **ChainBalanceManager Contract** (Source Chains)
   - **Vault Contract**: Manages token locking on Arbitrum, Rise, Appchain
   - **Cross-Chain Bridge**: Coordinates with BalanceManager for deposits/withdrawals
   - **Key Features:**
     - `sourceToSynthetic[sourceToken]` - Maps to synthetic token addresses on Rari
     - `syntheticToSource[syntheticToken]` - Reverse mapping for withdrawals
     - `userNonces[user]` - Automatic nonce increment for security
   - **Functions:** `bridgeToSynthetic()`, `handleWithdrawRequest()`
   - **Security:** Only Hyperlane mailbox can call `handle()` function

3. **TokenRegistry Contract** (Host Chain - Rari Testnet)
   - **Central Mapping Authority**: All cross-chain token relationships
   - **Maps**: Source tokens (WBTC on Arbitrum) → Synthetic tokens (gsWBTC on Rari)
   - **Decimal Conversion**: Handles different token decimal standards
   - **Chain Validation**: Integrates with HelperTestnet for supported chains

4. **SyntheticTokenFactory Contract** (Host Chain - Rari Testnet)
   - **Token Deployment**: Creates gsUSDT, gsWETH, gsWBTC synthetic tokens
   - **Registry Integration**: Automatically registers new tokens
   - **Clean Separation**: Deployment-only responsibilities

5. **SyntheticToken Contract** (Host Chain - Rari Testnet)
   - **ERC20 Implementation**: Standard token with registry integration
   - **Mint/Burn Capabilities**: Controlled by BalanceManager contract
   - **Decimal Standardization**: Configurable decimals for cross-chain compatibility

6. **HelperTestnet Contract** (Host Chain - Rari Testnet)
   - **Chain Configuration**: Stores mailbox addresses and domain IDs
   - **Network Registry**: Validates supported chains for cross-chain operations
   - **Gas Optimization**: Minimal on-chain data storage

## Cross-Chain Architecture & Flow

### Complete System Architecture
```
┌─────────────────────┐    Deposit Flow     ┌──────────────────────────┐
│   SOURCE CHAINS     │ ─────────────────► │     HOST CHAIN (Rari)    │
│                     │                    │                          │
│ • Arbitrum Sepolia  │  Hyperlane Bridge  │ • BalanceManager         │
│ • Rise Sepolia      │ ◄───────────────── │ • TokenRegistry          │
│ • Appchain Testnet  │    Withdraw Flow   │ • SyntheticTokens        │
│                     │                    │                          │
│ ChainBalanceManager │                    │ ┌──────────────────────┐ │
│ • Lock USDT/WETH    │                    │ │    DEX OPERATORS     │ │
│ • Bridge to gsTokens│                    │ │ • Trading Bots       │ │
│ • Handle withdraws  │                    │ │ • Order Books        │ │
└─────────────────────┘                    │ │ • Liquidity Pools    │ │
                                           │ └──────────────────────┘ │
                                           └──────────────────────────┘
```

### 1. **Deposit Flow**: Source Chain → Rari (Lock & Credit)
```
User on Arbitrum Sepolia:
┌─────────────────────────────────────────────────────────────────────────┐
│ 1. User: chainBalanceManager.deposit(USDT, 1000)                       │
│    → Locks 1000 USDT in ChainBalanceManager vault                      │
│                                                                         │
│ 2. User: chainBalanceManager.bridgeToSynthetic(USDT, 1000)             │
│    → Creates DepositNotification with nonce                            │
│    → Sends Hyperlane message to Rari BalanceManager                    │
│                                                                         │
│ 3. Rari BalanceManager.handle() receives message                       │
│    → Credits 1000 gsUSDT to user's trading account                     │
│    → balanceOf[user][tokenId] += 1000                                  │
└─────────────────────────────────────────────────────────────────────────┘
```

### 2. **Trading Flow**: On Rari (DEX Integration)
```
Trading on Rari Testnet:
┌─────────────────────────────────────────────────────────────────────────┐
│ 1. DEX Operator: balanceManager.lockTokens(user, gsUSDT, 500)          │
│    → Locks 500 gsUSDT for active order                                 │
│    → lockedBalanceOf[user][operator][tokenId] = 500                    │
│                                                                         │
│ 2. Trade Execution: Internal DEX logic                                 │
│    → User's 500 gsUSDT ↔ 0.1 gsWETH                                   │
│                                                                         │
│ 3. DEX Operator: balanceManager.unlockTokens(user, gsWETH, 0.1)        │
│    → Credits 0.1 gsWETH to user's available balance                    │
│    → balanceOf[user][gsWETH_tokenId] += 0.1                           │
└─────────────────────────────────────────────────────────────────────────┘
```

### 3. **Withdraw Flow**: Rari → Source Chain (Burn & Unlock)
```
User on Rari Testnet:
┌─────────────────────────────────────────────────────────────────────────┐
│ 1. User: balanceManager.requestWithdraw(                               │
│           gsWETH, 0.1, ARBITRUM_CHAIN_ID, userAddress)                │
│    → Burns 0.1 gsWETH from user's balance                              │
│    → Creates WithdrawMessage with nonce                                │
│    → Sends Hyperlane message to Arbitrum ChainBalanceManager           │
│                                                                         │
│ 2. Arbitrum ChainBalanceManager.handle() receives message              │
│    → Unlocks 0.1 WETH from vault                                       │
│    → Transfers to user's address on Arbitrum                           │
│    → unlockedBalanceOf[user][WETH] += 0.1                             │
│                                                                         │
│ 3. User: chainBalanceManager.claim(WETH)                               │
│    → Withdraws unlocked WETH to user's wallet                          │
└─────────────────────────────────────────────────────────────────────────┘
```

### Message Flow Security
```
Source Chain                    Host Chain (Rari)
┌─────────────────┐            ┌─────────────────┐
│ DepositNotification         │ │ WithdrawMessage │
│ ├── messageType: 2          │ │ ├── messageType: 1
│ ├── syntheticToken          │ │ ├── syntheticToken  
│ ├── user                    │ │ ├── recipient
│ ├── amount                  │ │ ├── amount
│ ├── sourceChainId           │ │ ├── targetChainId
│ └── nonce (auto-increment)  │ │ └── nonce (auto-increment)
└─────────────────┘            └─────────────────┘
        │                               │
        └── Hyperlane Mailbox ──────────┘
            • No IGP fees required
            • Custom Espresso deployment
            • Replay protection via nonces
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

## Complete Deployment Flow

### **Phase 1: Deploy Host Chain (Rari)**
```bash
# Deploy BalanceManager, TokenRegistry, SyntheticTokenFactory, and synthetic tokens
make deploy-gtx-rari
```
**Output**: BalanceManager, TokenRegistry, SyntheticTokenFactory, gsUSDT, gsWETH, gsWBTC addresses

### **Phase 2: Deploy Source Chains**
```bash
# Deploy ChainBalanceManager and mock tokens on each source chain
make deploy-gtx-arbitrum
make deploy-gtx-rise
make deploy-gtx-appchain
```
**Output**: ChainBalanceManager, USDT, WETH, WBTC addresses per chain

### **Phase 3: Configure Cross-Chain Integration**
```bash
# For each source chain, configure complete integration:
CHAIN_BALANCE_MANAGER=0x123... \
DESTINATION_BALANCE_MANAGER=0x456... \
TOKEN_REGISTRY=0x789... \
USDT_ADDR=0xabc... WETH_ADDR=0xdef... WBTC_ADDR=0x111... \
GS_USDT_ADDR=0x222... GS_WETH_ADDR=0x333... GS_WBTC_ADDR=0x444... \
DESTINATION_DOMAIN=1918988905 \
make configure-cross-chain NETWORK=arbitrum_sepolia
```

### **Phase 4: Test Cross-Chain Flows**
```bash
# Test complete bridge functionality
make test-gtx

# Manual testing:
# 1. Bridge: chainBalanceManager.bridgeToSynthetic(token, amount)
# 2. Trade: balanceManager.lockBalance(user, operator, tokenId, amount)  
# 3. Withdraw: balanceManager.requestWithdraw(syntheticToken, amount, targetChain, recipient)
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