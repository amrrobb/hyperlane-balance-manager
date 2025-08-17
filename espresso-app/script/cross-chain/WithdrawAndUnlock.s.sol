// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {BalanceManager} from "../../src/BalanceManager.sol";
import {ChainBalanceManager} from "../../src/ChainBalanceManager.sol";
import {SyntheticToken} from "../../src/SyntheticToken.sol";
import {MockERC20} from "../../src/mock/MockERC20.sol";

/**
 * @title Withdraw and Unlock Cross-Chain Flow
 * @dev Demonstrates how to withdraw synthetic tokens from Rari and unlock original tokens on source chain
 * 
 * Usage: forge script script/cross-chain/WithdrawAndUnlock.s.sol --rpc-url $RARI_TESTNET_RPC --broadcast --private-key $PRIVATE_KEY
 */
contract WithdrawAndUnlockScript is Script {
    // Deployed contract addresses
    address constant RARI_BALANCE_MANAGER = 0x6B40180257ff6a4be782db5D847d125d3dbf6967;
    address constant RARI_GS_USDT = 0xdc24D265fd29597d29A2bC6311614B1e06a12687;
    address constant ARBITRUM_CHAIN_BALANCE_MANAGER = 0x3045d3F470DC234909fe385c6432C33B1Bf83142;
    address constant ARBITRUM_USDT = 0x5eafC52D170ff391D41FBA99A7e91b9c4D49929a;
    
    uint32 constant ARBITRUM_CHAIN_ID = 421614;
    uint32 constant RARI_CHAIN_ID = 1918988905;
    
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);
        
        console.log("=== GTX Cross-Chain Withdraw & Unlock Flow ===");
        console.log("Deployer:", deployer);
        console.log("Source Chain: Rari Testnet (Chain ID: %s)", RARI_CHAIN_ID);
        console.log("Destination Chain: Arbitrum Sepolia (Chain ID: %s)", ARBITRUM_CHAIN_ID);
        console.log("");
        
        // Start broadcasting transactions
        vm.startBroadcast(deployerPrivateKey);
        
        // Step 1: Check synthetic token balance on Rari
        console.log("Step 1: Checking synthetic token balance on Rari...");
        BalanceManager balanceManager = BalanceManager(RARI_BALANCE_MANAGER);
        SyntheticToken gsUSDT = SyntheticToken(RARI_GS_USDT);
        
        uint256 tokenId = balanceManager.tokenToId(RARI_GS_USDT);
        uint256 syntheticBalance = balanceManager.balanceOf(deployer, tokenId);
        
        console.log("Synthetic token ID:", tokenId);
        console.log("Current gsUSDT balance:", syntheticBalance);
        
        if (syntheticBalance == 0) {
            console.log("ERROR: No synthetic tokens to withdraw!");
            console.log("Please run the deposit script first or ensure you have gsUSDT balance");
            vm.stopBroadcast();
            return;
        }
        
        // For demo purposes, withdraw 50% of balance or 50 USDT, whichever is smaller
        uint256 withdrawAmount = syntheticBalance / 2;
        uint256 maxWithdraw = 50 * 10**6; // 50 USDT max
        if (withdrawAmount > maxWithdraw) {
            withdrawAmount = maxWithdraw;
        }
        if (withdrawAmount == 0) {
            withdrawAmount = syntheticBalance; // Withdraw all if very small
        }
        
        console.log("Amount to withdraw:", withdrawAmount);
        
        // Step 2: Request withdrawal (burns synthetic tokens and sends cross-chain message)
        console.log("");
        console.log("Step 2: Requesting withdrawal to Arbitrum...");
        console.log("This will burn gsUSDT and send cross-chain unlock message");
        
        balanceManager.requestWithdraw(
            RARI_GS_USDT,
            withdrawAmount,
            ARBITRUM_CHAIN_ID,
            deployer  // recipient
        );
        
        uint256 userNonce = balanceManager.userNonces(deployer);
        uint256 remainingBalance = balanceManager.balanceOf(deployer, tokenId);
        
        console.log("Withdrawal request sent!");
        console.log("User nonce:", userNonce);
        console.log("Remaining gsUSDT balance:", remainingBalance);
        console.log("");
        
        vm.stopBroadcast();
        
        // Step 3: Information about verification on Arbitrum
        console.log("=== Next Steps ===");
        console.log("1. Wait for Hyperlane message delivery (usually 1-5 minutes)");
        console.log("2. Check unlocked token balance on Arbitrum:");
        console.log("   - Contract: %s", ARBITRUM_CHAIN_BALANCE_MANAGER);
        console.log("   - Use: cast call %s \"unlockedBalanceOf(address,address)\" %s %s --rpc-url $ARBITRUM_SEPOLIA_RPC", ARBITRUM_CHAIN_BALANCE_MANAGER, deployer, ARBITRUM_USDT);
        console.log("3. Withdraw unlocked tokens to your wallet:");
        console.log("   - Use: cast send %s \"withdraw(address,uint256)\" %s %s --rpc-url $ARBITRUM_SEPOLIA_RPC --private-key $PRIVATE_KEY", ARBITRUM_CHAIN_BALANCE_MANAGER, ARBITRUM_USDT, withdrawAmount);
        console.log("4. Or use the verification script:");
        console.log("   - forge script script/cross-chain/VerifyWithdraw.s.sol --rpc-url $ARBITRUM_SEPOLIA_RPC");
        console.log("");
        console.log("=== Transaction Summary ===");
        console.log("- Source: Burned %s gsUSDT on Rari", withdrawAmount);
        console.log("- Destination: Will unlock %s USDT on Arbitrum", withdrawAmount);
        console.log("- Cross-chain message sent via Hyperlane mailbox");
        console.log("- User can withdraw unlocked tokens after message delivery");
    }
}