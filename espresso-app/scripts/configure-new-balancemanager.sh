#!/bin/bash

# Configure New BalanceManager with Source Chains and Update ChainBalanceManagers
# This script sets up the entire cross-chain configuration

set -e

echo "🔧 Configuring New BalanceManager and Updating ChainBalanceManagers"

# Load environment from current directory
if [ -f ".env" ]; then
    source ".env"
else
    echo "❌ .env file not found in current directory"
    exit 1
fi

# New addresses from deployment
NEW_BALANCE_MANAGER="0xDf997311A013F15Df5264172f3a448B14917CFE8"
NEW_GS_USDT="0x8bA339dDCC0c7140dC6C2E268ee37bB308cd4C68"
NEW_GS_WETH="0xC7A1777e80982E01e07406e6C6E8B30F5968F836"
NEW_GS_WBTC="0x996BB75Aa83EAF0Ee2916F3fb372D16520A99eEF"

# Chain configurations
RARI_RPC="https://rari.caff.testnet.espresso.network"
RARI_DOMAIN="1918988905"

ARBITRUM_RPC="https://sepolia-rollup.arbitrum.io/rpc"
ARBITRUM_DOMAIN="421614"
ARBITRUM_CHAIN_BALANCE_MANAGER="0x3045d3F470DC234909fe385c6432C33B1Bf83142"

RISE_RPC="https://testnet.rpc.risescan.org"
RISE_DOMAIN="11155931"
RISE_CHAIN_BALANCE_MANAGER="0xdd7bFBE108A6D22a0f809391291462EafCd9DC98"

APPCHAIN_RPC="https://appchain.caff.testnet.espresso.network"
APPCHAIN_DOMAIN="4661"
APPCHAIN_CHAIN_BALANCE_MANAGER="0xDD239eD29C963B4acf8092bf43842208F9c2A51a"

echo "📋 Configuration Summary:"
echo "  New BalanceManager: $NEW_BALANCE_MANAGER"
echo "  Source Chains: Arbitrum ($ARBITRUM_DOMAIN), Rise ($RISE_DOMAIN), Appchain ($APPCHAIN_DOMAIN)"
echo ""

echo "🔧 Step 1: Configure source chains in new BalanceManager..."

# Configure Arbitrum Sepolia
echo "1.1 Adding Arbitrum Sepolia..."
cast send $NEW_BALANCE_MANAGER \
  'addSupportedChain(uint32,address)' \
  $ARBITRUM_DOMAIN $ARBITRUM_CHAIN_BALANCE_MANAGER \
  --private-key $PRIVATE_KEY \
  --rpc-url $RARI_RPC \
  --gas-limit 200000

# Configure Rise Sepolia
echo "1.2 Adding Rise Sepolia..."
cast send $NEW_BALANCE_MANAGER \
  'addSupportedChain(uint32,address)' \
  $RISE_DOMAIN $RISE_CHAIN_BALANCE_MANAGER \
  --private-key $PRIVATE_KEY \
  --rpc-url $RARI_RPC \
  --gas-limit 200000

# Configure Appchain Testnet
echo "1.3 Adding Appchain Testnet..."
cast send $NEW_BALANCE_MANAGER \
  'addSupportedChain(uint32,address)' \
  $APPCHAIN_DOMAIN $APPCHAIN_CHAIN_BALANCE_MANAGER \
  --private-key $PRIVATE_KEY \
  --rpc-url $RARI_RPC \
  --gas-limit 200000

echo "✅ Source chains configured in BalanceManager"
echo ""

echo "🔧 Step 2: Update ChainBalanceManagers with new destination..."

# Update Arbitrum ChainBalanceManager
echo "2.1 Updating Arbitrum ChainBalanceManager destination..."
cast send $ARBITRUM_CHAIN_BALANCE_MANAGER \
  'setDestinationConfig(uint32,address)' \
  $RARI_DOMAIN $NEW_BALANCE_MANAGER \
  --private-key $PRIVATE_KEY \
  --rpc-url $ARBITRUM_RPC \
  --gas-limit 200000

# Update Rise ChainBalanceManager
echo "2.2 Updating Rise ChainBalanceManager destination..."
cast send $RISE_CHAIN_BALANCE_MANAGER \
  'setDestinationConfig(uint32,address)' \
  $RARI_DOMAIN $NEW_BALANCE_MANAGER \
  --private-key $PRIVATE_KEY \
  --rpc-url $RISE_RPC \
  --gas-limit 200000

# Update Appchain ChainBalanceManager
echo "2.3 Updating Appchain ChainBalanceManager destination..."
cast send $APPCHAIN_CHAIN_BALANCE_MANAGER \
  'setDestinationConfig(uint32,address)' \
  $RARI_DOMAIN $NEW_BALANCE_MANAGER \
  --private-key $PRIVATE_KEY \
  --rpc-url $APPCHAIN_RPC \
  --gas-limit 200000

echo "✅ ChainBalanceManagers updated"
echo ""

echo "🎉 Configuration Complete!"
echo ""
echo "📋 Updated Addresses:"
echo "  BalanceManager: $NEW_BALANCE_MANAGER"
echo "  gsUSDT: $NEW_GS_USDT"
echo "  gsWETH: $NEW_GS_WETH"
echo "  gsWBTC: $NEW_GS_WBTC"
echo ""
echo "🚀 Ready for testing with the fixed struct encoding!"