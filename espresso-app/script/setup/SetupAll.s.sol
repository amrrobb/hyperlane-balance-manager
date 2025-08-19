// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";

/**
 * @title Setup All Chains Script
 * @dev Runs the complete setup for all chains in sequence
 * 
 * Usage: forge script script/setup/SetupAll.s.sol --sig "run()" --private-key $PRIVATE_KEY
 * 
 * Note: This script provides instructions but you need to run each chain setup individually
 * since we can't broadcast to multiple RPCs in one script.
 */
contract SetupAllScript is Script {
    
    function run() external view {
        console.log("=== GTX Cross-Chain System Setup ===");
        console.log("");
        console.log("This setup will configure token whitelisting across all chains.");
        console.log("You need to run these commands in sequence:");
        console.log("");
        
        console.log("1. Setup Rari (Host Chain):");
        console.log("   make setup-rari");
        console.log("   OR: forge script script/setup/WhitelistTokens.s.sol --sig \"setupRari()\" --rpc-url rari_testnet --broadcast --private-key $PRIVATE_KEY");
        console.log("");
        
        console.log("2. Setup Arbitrum (Source Chain):");
        console.log("   make setup-arbitrum");
        console.log("   OR: forge script script/setup/WhitelistTokens.s.sol --sig \"setupArbitrum()\" --rpc-url arbitrum_sepolia --broadcast --private-key $PRIVATE_KEY");
        console.log("");
        
        console.log("3. Setup Rise (Source Chain):");
        console.log("   make setup-rise");
        console.log("   OR: forge script script/setup/WhitelistTokens.s.sol --sig \"setupRise()\" --rpc-url rise_sepolia --broadcast --private-key $PRIVATE_KEY");
        console.log("");
        
        console.log("4. Setup Appchain (Source Chain):");
        console.log("   make setup-appchain");
        console.log("   OR: forge script script/setup/WhitelistTokens.s.sol --sig \"setupAppchain()\" --rpc-url appchain_testnet --broadcast --private-key $PRIVATE_KEY");
        console.log("");
        
        console.log("=== What this setup does ===");
        console.log("");
        console.log("Host Chain (Rari):");
        console.log("- Registers synthetic tokens (gsUSDT, gsWETH, gsWBTC) in TokenRegistry");
        console.log("- Adds token mappings for all source chains");
        console.log("- Adds synthetic tokens to BalanceManager");
        console.log("- Configures supported chains for withdrawals");
        console.log("");
        console.log("Source Chains (Arbitrum, Rise, Appchain):");
        console.log("- Whitelists source tokens (USDT, WETH, WBTC) in ChainBalanceManager");
        console.log("- Maps source tokens to their synthetic counterparts");
        console.log("");
        console.log("After setup, users can:");
        console.log("- Deposit tokens on any source chain");
        console.log("- Receive synthetic tokens on Rari");
        console.log("- Trade synthetic tokens on Rari");
        console.log("- Withdraw back to any source chain");
        console.log("");
        console.log("Run: make setup-all-chains (this will guide you through each step)");
    }
}