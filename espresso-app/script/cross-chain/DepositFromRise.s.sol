// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {ChainBalanceManager} from "../../src/ChainBalanceManager.sol";
import {MockERC20} from "../../src/mock/MockERC20.sol";

/**
 * @title Deposit from Rise to Rari
 * @dev Test deposit and bridge from Rise Sepolia to Rari Testnet
 * 
 * Usage: forge script script/cross-chain/DepositFromRise.s.sol --rpc-url rise_sepolia --broadcast --private-key $PRIVATE_KEY
 */
contract DepositFromRiseScript is Script {
    address constant RISE_CHAIN_BALANCE_MANAGER = 0xdd7bFBE108A6D22a0f809391291462EafCd9DC98;
    address constant RISE_USDT = 0x7A82c3054ACD15135BD41e054f0A45124Ef75b79;
    
    uint256 constant DEPOSIT_AMOUNT = 30 * 10**6; // 30 USDT
    
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);
        
        console.log("=== GTX Deposit: Rise to Rari ===");
        console.log("User:", deployer);
        console.log("Source Chain: Rise Sepolia (11155931)");
        console.log("Destination Chain: Rari Testnet (1918988905)");
        console.log("Amount:", DEPOSIT_AMOUNT, "USDT");
        console.log("");
        
        vm.startBroadcast(deployerPrivateKey);
        
        ChainBalanceManager chainBalanceManager = ChainBalanceManager(RISE_CHAIN_BALANCE_MANAGER);
        MockERC20 usdt = MockERC20(RISE_USDT);
        
        // Check and mint USDT if needed
        uint256 currentBalance = usdt.balanceOf(deployer);
        console.log("Current USDT balance:", currentBalance);
        
        if (currentBalance < DEPOSIT_AMOUNT) {
            console.log("Minting USDT for deposit...");
            usdt.mint(deployer, DEPOSIT_AMOUNT);
            console.log("New USDT balance:", usdt.balanceOf(deployer));
        }
        
        // Get initial nonce
        uint256 initialNonce = chainBalanceManager.userNonces(deployer);
        console.log("User nonce before deposit:", initialNonce);
        
        // Approve and deposit
        console.log("1. Approving USDT...");
        usdt.approve(RISE_CHAIN_BALANCE_MANAGER, DEPOSIT_AMOUNT);
        
        console.log("2. Depositing to ChainBalanceManager...");
        chainBalanceManager.deposit(RISE_USDT, DEPOSIT_AMOUNT);
        
        console.log("3. Bridging to synthetic tokens on Rari...");
        chainBalanceManager.bridgeToSynthetic(RISE_USDT, DEPOSIT_AMOUNT);
        
        uint256 finalNonce = chainBalanceManager.userNonces(deployer);
        
        vm.stopBroadcast();
        
        console.log("");
        console.log("[SUCCESS] Cross-chain deposit completed!");
        console.log("User nonce after bridge:", finalNonce);
        console.log("");
        console.log("=== MESSAGE TRACKING ===");
        console.log("Find the transaction hash from the output above");
        console.log("Look for the 'Dispatch' event in the transaction logs");
        console.log("The messageId will be in the event data");
        console.log("");
        console.log("Expected result:");
        console.log("- 30 gsUSDT will be minted on Rari Testnet");
        console.log("- Check with: make verify-balance-rari");
        console.log("- Message delivery: 2-5 minutes via Hyperlane");
    }
}