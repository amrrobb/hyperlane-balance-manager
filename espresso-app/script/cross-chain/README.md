# GTX Cross-Chain Interaction Scripts

This directory contains scripts that demonstrate the complete GTX cross-chain synthetic token system. These scripts show developers how to interact with the deployed contracts across multiple chains.

## 🏗️ Architecture Overview

The GTX system operates across multiple chains:

- **Host Chain (Rari Testnet)**: Where synthetic tokens live and trading happens
- **Source Chains**: Where original tokens are locked
  - Arbitrum Sepolia
  - Rise Sepolia  
  - Appchain Testnet

## 📋 Prerequisites

1. **Environment Setup**:
   ```bash
   # Copy and configure environment variables
   cp .env.example .env
   
   # Set your private key in .env
   PRIVATE_KEY=your_private_key_here
   ```

2. **Required Tools**:
   - [Foundry](https://book.getfoundry.sh/getting-started/installation)
   - Access to testnet RPCs

3. **Test Tokens**:
   - Scripts will automatically mint test tokens as needed
   - Ensure you have some testnet ETH for gas

## 🚀 Quick Start Demo

### Option 1: Complete Guided Demo
```bash
# See full instructions and run step by step
make demo-complete

# Follow the displayed instructions:
make demo-deposit    # Step 1: Deposit on Arbitrum
# Wait 2-5 minutes...
make demo-withdraw   # Step 2: Withdraw from Rari  
# Wait 2-5 minutes...
make demo-verify     # Step 3: Verify unlock on Arbitrum
```

### Option 2: Individual Scripts

#### 1. Deposit & Mint Flow (Arbitrum → Rari)
```bash
# Deposit USDT on Arbitrum and mint gsUSDT on Rari
make deposit-arbitrum

# Or run directly with forge:
forge script script/cross-chain/DepositAndMint.s.sol \
  --rpc-url arbitrum_sepolia \
  --broadcast --private-key $PRIVATE_KEY
```

#### 2. Verify Synthetic Balance on Rari
```bash
# Check if synthetic tokens were minted
make verify-balance-rari

# Or run directly:
forge script script/cross-chain/VerifyBalance.s.sol \
  --rpc-url rari_testnet
```

#### 3. Withdraw & Unlock Flow (Rari → Arbitrum)
```bash
# Withdraw gsUSDT from Rari and unlock USDT on Arbitrum
make withdraw-rari

# Or run directly:
forge script script/cross-chain/WithdrawAndUnlock.s.sol \
  --rpc-url rari_testnet \
  --broadcast --private-key $PRIVATE_KEY
```

#### 4. Verify Unlock Status on Source Chain
```bash
# Check if original tokens were unlocked
make verify-unlock-arbitrum

# Or run directly:
forge script script/cross-chain/VerifyWithdraw.s.sol \
  --rpc-url arbitrum_sepolia
```

## 📁 Script Files

| Script | Purpose | Chain | Transactions |
|--------|---------|-------|-------------|
| `CrossChainDemo.s.sol` | Complete demo with all flows | Multi-chain | Yes |
| `DepositAndMint.s.sol` | Deposit tokens on source chain | Source | Yes |
| `WithdrawAndUnlock.s.sol` | Withdraw from Rari to source | Rari | Yes |
| `VerifyBalance.s.sol` | Check synthetic balances | Rari | No |
| `VerifyWithdraw.s.sol` | Check unlock status | Source | No |

## 🔄 Complete Flow Example

Here's what happens in a complete cross-chain operation:

### 1. Deposit & Mint (Source → Host)
```
User on Arbitrum:
┌─────────────────────────────────┐
│ 1. Mint 100 USDT (if needed)   │
│ 2. Approve ChainBalanceManager  │
│ 3. Deposit 100 USDT            │
│ 4. Bridge to synthetic tokens  │
└─────────────────────────────────┘
                  │
                  │ Hyperlane Message
                  ▼
User on Rari:
┌─────────────────────────────────┐
│ ✅ Receive 100 gsUSDT           │
│ ✅ Ready for trading            │
└─────────────────────────────────┘
```

### 2. Withdraw & Unlock (Host → Source)
```
User on Rari:
┌─────────────────────────────────┐
│ 1. Request withdraw 50 gsUSDT   │
│ 2. Burn 50 gsUSDT               │
│ 3. Send unlock message         │
└─────────────────────────────────┘
                  │
                  │ Hyperlane Message
                  ▼
User on Arbitrum:
┌─────────────────────────────────┐
│ ✅ 50 USDT unlocked             │
│ ✅ Ready to withdraw            │
└─────────────────────────────────┘
```

## ⚙️ Configuration

### Supported Chains

The scripts support these testnets out of the box:

| Chain | Chain ID | RPC | Purpose |
|-------|----------|-----|---------|
| Rari Testnet | 1918988905 | `https://rari.caff.testnet.espresso.network` | Host chain |
| Arbitrum Sepolia | 421614 | `https://arb-sepolia.g.alchemy.com/v2/...` | Source chain |
| Rise Sepolia | 11155931 | `https://testnet.riselabs.xyz` | Source chain |
| Appchain Testnet | 4661 | `https://appchain.caff.testnet.espresso.network` | Source chain |

### Contract Addresses

All deployed contract addresses are hardcoded in the scripts and match the addresses in `deployed-contracts.ts`.

## 🔍 Troubleshooting

### Common Issues

1. **"No synthetic tokens found"**
   - Wait longer for Hyperlane message delivery (2-5 minutes)
   - Check that you have USDT balance on source chain
   - Verify the deposit transaction succeeded

2. **"No unlocked tokens found"**
   - Wait longer for Hyperlane message delivery
   - Check that withdrawal transaction succeeded on Rari
   - Verify you had synthetic tokens to withdraw

3. **"Insufficient balance" errors**
   - Scripts automatically mint test tokens if needed
   - Ensure you have testnet ETH for gas fees

### Message Delivery Times

Hyperlane cross-chain messages typically take:
- **Normal**: 1-3 minutes
- **Heavy traffic**: 3-5 minutes
- **Network issues**: Up to 10 minutes

### Manual Verification

You can manually check balances using cast:

```bash
# Check synthetic balance on Rari
cast call $BALANCE_MANAGER "balanceOf(address,uint256)" $USER_ADDRESS 1 \
  --rpc-url rari_testnet

# Check unlocked balance on Arbitrum  
cast call $CHAIN_BALANCE_MANAGER "unlockedBalanceOf(address,address)" $USER_ADDRESS $USDT_ADDRESS \
  --rpc-url arbitrum_sepolia
```

## 🛠️ For Developers

### Adding New Chains

To add support for a new source chain:

1. Deploy ChainBalanceManager and mock tokens on the new chain
2. Update contract addresses in the scripts
3. Add RPC URL configuration
4. Update chain mappings in verification scripts

### Modifying Token Amounts

Change the `DEMO_AMOUNT` constant in scripts:

```solidity
uint256 constant DEMO_AMOUNT = 100 * 10**6; // 100 USDT
```

### Custom Verification Logic

Scripts include detailed logging and verification. You can extend them with custom business logic for your specific use case.

## 📝 Example Usage Session

```bash
# Terminal session example
$ make demo-complete
==========================================
GTX Cross-Chain Demo - Complete Flow  
==========================================

This demo will guide you through:
1. Depositing USDT on Arbitrum
2. Minting gsUSDT on Rari
3. Withdrawing gsUSDT from Rari
4. Unlocking USDT on Arbitrum

Step 1: Run 'make demo-deposit'
Step 2: Wait 2-5 minutes for message delivery
Step 3: Run 'make demo-withdraw'
Step 4: Wait 2-5 minutes for message delivery
Step 5: Run 'make demo-verify'

Ready to start? Run: make demo-deposit

$ make demo-deposit
=== Running Cross-Chain Deposit Demo on Arbitrum ===
Chain: Arbitrum Sepolia
User: 0x1234...
Amount: 50000000
Minting USDT for demo...
Approving USDT...
Depositing to ChainBalanceManager...
Bridging to synthetic tokens...
✅ Deposit completed!
User nonce: 1
⏳ Waiting for Hyperlane message delivery...

# Wait 2-5 minutes...

$ make demo-withdraw
=== Running Cross-Chain Withdraw Demo on Rari ===
Chain: Rari Testnet
User: 0x1234...
gsUSDT Token ID: 1
gsUSDT Balance: 50000000
✅ Synthetic tokens received!
Withdrawing back to Arbitrum...
Withdraw amount: 25000000
✅ Withdrawal request completed!
```

This comprehensive setup allows developers to easily understand and interact with the GTX cross-chain system!