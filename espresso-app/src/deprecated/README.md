# 🗑️ Deprecated Contracts

This folder contains contracts that are **OBSOLETE** and should **NOT** be deployed or used in production.

## ⚠️ Warning

**DO NOT DEPLOY** any contracts in this folder. They are kept for reference purposes only.

## 📁 Deprecated Contracts

| Contract | Reason | Replaced By | Date Deprecated |
|----------|--------|-------------|-----------------|
| `SyntheticTokenBridge.sol` | Conflicts with GTX architecture | `BalanceManager` + `ChainBalanceManager` | 2024-08-16 |

## 🔄 Migration Guide

### SyntheticTokenBridge → GTX Architecture

**Old Pattern (DEPRECATED):**
```solidity
// ❌ Don't use
SyntheticTokenBridge.lockAndMint(token, amount, destination, recipient);
```

**New Pattern (CURRENT):**
```solidity
// ✅ Use this instead
// 1. On source chain
ChainBalanceManager.bridgeToSynthetic(token, amount);

// 2. On host chain (Rari)  
BalanceManager.requestWithdraw(syntheticToken, amount, targetChain, recipient);
```

## 🧹 Cleanup Policy

Deprecated contracts will be:
1. **Moved to this folder** when deprecated
2. **Documented** with clear deprecation notices
3. **Removed entirely** after 6 months if no longer needed for reference

## 📞 Questions?

If you need to understand why a contract was deprecated or how to migrate, check:
1. The deprecation notice in the contract file
2. The git commit that moved it here
3. The current architecture documentation in `/CLAUDE.md`