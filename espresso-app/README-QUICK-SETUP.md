# 🚀 Quick Setup Guide - After Redeployment

## ⚡ When you redeploy BalanceManager:

### **Step 1: Fix Token Registration**
```bash
# Register gsUSDT in TokenRegistry and BalanceManager
forge script script/setup/RegisterTokens.s.sol:RegisterTokens --rpc-url rari_testnet --broadcast
```

### **Step 2: Update ChainBalanceManager Mappings**
```bash
# Update all source chains to use correct gsUSDT address
forge script script/setup/ForceUpdateMappings.s.sol:ForceUpdateMappings --rpc-url appchain_testnet --broadcast
# Repeat for other chains if needed
```

### **Step 3: Test Cross-Chain Flow**
```bash
# Test deposit from Appchain to Rari
forge script script/cross-chain/DepositFromAppchain.s.sol --rpc-url appchain_testnet --broadcast
```

### **Step 4: Verify Results**
```bash
# Check user balance in BalanceManager (wait 2-3 minutes for message delivery)
cast call 0xDf997311A013F15Df5264172f3a448B14917CFE8 "balanceOf(address,uint256)" [USER_ADDRESS] 1 --rpc-url rari_testnet
```

## 🔧 Key Addresses:
- **gsUSDT**: `0x8bA339dDCC0c7140dC6C2E268ee37bB308cd4C68`
- **TokenRegistry**: `0x13013075DFc0793f2C6E258d9a3c40881E6DA43F` 
- **BalanceManager**: `0xDf997311A013F15Df5264172f3a448B14917CFE8`
- **Appchain ChainBalanceManager**: `0xDD239eD29C963B4acf8092bf43842208F9c2A51a`

## 🚨 Common Issues:
1. **TokenRegistry not registered** → Run RegisterTokens.s.sol
2. **Wrong gsUSDT address in mappings** → Run ForceUpdateMappings.s.sol  
3. **Message delivery failing** → Check Hyperlane Explorer for "execution reverted"

## ✅ Success Indicators:
- TokenRegistry: `isRegisteredToken(gsUSDT) = true`
- BalanceManager: `tokenToId(gsUSDT) = 1`
- ChainBalanceManager: `sourceToSynthetic(USDT) = gsUSDT`
- User balance: `balanceOf(user, 1) > 0` after message delivery