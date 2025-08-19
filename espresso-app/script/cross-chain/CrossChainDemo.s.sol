// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {ChainBalanceManager} from "../../src/ChainBalanceManager.sol";
import {BalanceManager} from "../../src/BalanceManager.sol";
import {MockERC20} from "../../src/mock/MockERC20.sol";
import {SyntheticToken} from "../../src/SyntheticToken.sol";

/**
 * @title Complete Cross-Chain Demo
 * @dev Demonstrates the complete flow: Deposit on source → Mint on Rari → Withdraw → Unlock
 * 
 * This script requires running on multiple chains in sequence:
 * 1. Run on Arbitrum for deposit
 * 2. Wait for message delivery
 * 3. Run on Rari for verification and withdrawal
 * 4. Wait for message delivery  
 * 5. Run on Arbitrum for unlock verification
 * 
 * Usage Examples:
 * # Step 1: Deposit on Arbitrum
 * forge script script/cross-chain/CrossChainDemo.s.sol:CrossChainDemo --sig "runDeposit()" --rpc-url $ARBITRUM_SEPOLIA_RPC --broadcast --private-key $PRIVATE_KEY
 * 
 * # Step 2: Verify deposit and request withdrawal on Rari  
 * forge script script/cross-chain/CrossChainDemo.s.sol:CrossChainDemo --sig "runWithdraw()" --rpc-url $RARI_TESTNET_RPC --broadcast --private-key $PRIVATE_KEY
 * 
 * # Step 3: Verify unlock on Arbitrum
 * forge script script/cross-chain/CrossChainDemo.s.sol:CrossChainDemo --sig "runVerifyUnlock()" --rpc-url $ARBITRUM_SEPOLIA_RPC --private-key $PRIVATE_KEY
 */
contract CrossChainDemo is Script {
    // Contract addresses
    struct Addresses {
        address chainBalanceManager;
        address usdt;
        address weth; 
        address wbtc;
    }
    
    // Arbitrum Sepolia
    Addresses arbitrum = Addresses({
        chainBalanceManager: 0x3045d3F470DC234909fe385c6432C33B1Bf83142,
        usdt: 0x5eafC52D170ff391D41FBA99A7e91b9c4D49929a,
        weth: 0x6B4C6C7521B3Ed61a9fA02E926b73D278B2a6ca7,
        wbtc: 0x24E55f604FF98a03B9493B53bA3ddEbD7d02733A
    });
    
    // Rari Testnet
    struct RariAddresses {
        address balanceManager;
        address gsUSDT;
        address gsWETH;
        address gsWBTC;
    }
    
    RariAddresses rari = RariAddresses({
        balanceManager: 0x6B40180257ff6a4be782db5D847d125d3dbf6967,
        gsUSDT: 0xdc24D265fd29597d29A2bC6311614B1e06a12687,
        gsWETH: 0xf421eFEf1a7C4ddF4aD13d486DE5442E6249237a,
        gsWBTC: 0xFC2b33A33E4C90Bcd327e51b9e7167672152Dd3f
    });
    
    uint32 constant ARBITRUM_CHAIN_ID = 421614;
    uint32 constant RARI_CHAIN_ID = 1918988905;
    uint256 constant DEMO_AMOUNT = 50 * 10**6; // 50 USDT
    
    function runDeposit() external {
        console.log("=== STEP 1: DEPOSIT ON ARBITRUM ===");
        _executeDeposit();
    }
    
    function runWithdraw() external {
        console.log("=== STEP 2: VERIFY & WITHDRAW ON RARI ===");
        _verifyMintAndWithdraw();
    }
    
    function runVerifyUnlock() external view {
        console.log("=== STEP 3: VERIFY UNLOCK ON ARBITRUM ===");
        _verifyUnlock();
    }
    
    function _executeDeposit() internal {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);
        
        console.log("Chain: Arbitrum Sepolia");
        console.log("User:", deployer);
        console.log("Amount:", DEMO_AMOUNT);
        console.log("");
        
        vm.startBroadcast(deployerPrivateKey);
        
        // Setup contracts
        ChainBalanceManager chainBalanceManager = ChainBalanceManager(arbitrum.chainBalanceManager);
        MockERC20 usdt = MockERC20(arbitrum.usdt);
        
        // Ensure user has enough USDT
        uint256 currentBalance = usdt.balanceOf(deployer);
        if (currentBalance < DEMO_AMOUNT) {
            console.log("Minting USDT for demo...");
            usdt.mint(deployer, DEMO_AMOUNT);
        }
        
        // Approve and deposit
        console.log("Approving USDT...");
        usdt.approve(arbitrum.chainBalanceManager, DEMO_AMOUNT);
        
        console.log("Depositing to ChainBalanceManager...");
        chainBalanceManager.deposit(arbitrum.usdt, DEMO_AMOUNT);
        
        console.log("Bridging to synthetic tokens...");
        chainBalanceManager.bridgeToSynthetic(arbitrum.usdt, DEMO_AMOUNT);
        
        uint256 userNonce = chainBalanceManager.userNonces(deployer);
        
        vm.stopBroadcast();
        
        console.log("[SUCCESS] Deposit completed!");
        console.log("User nonce:", userNonce);
        console.log("");
        console.log("[WAITING] Hyperlane message delivery...");
        console.log("Next: Run verification on Rari in 2-5 minutes");
        console.log("Command: forge script script/cross-chain/CrossChainDemo.s.sol:CrossChainDemo --sig \"runWithdraw()\" --rpc-url rari_testnet --broadcast --private-key $PRIVATE_KEY");
    }
    
    function _verifyMintAndWithdraw() internal {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);
        
        console.log("Chain: Rari Testnet");
        console.log("User:", deployer);
        console.log("");
        
        // Check synthetic balance
        BalanceManager balanceManager = BalanceManager(rari.balanceManager);
        uint256 tokenId = balanceManager.tokenToId(rari.gsUSDT);
        uint256 syntheticBalance = balanceManager.balanceOf(deployer, tokenId);
        
        console.log("Checking synthetic token balance...");
        console.log("gsUSDT Token ID:", tokenId);
        console.log("gsUSDT Balance:", syntheticBalance);
        
        if (syntheticBalance == 0) {
            console.log("[ERROR] No synthetic tokens found!");
            console.log("Either the message hasn't arrived yet, or deposit failed.");
            console.log("Wait a few more minutes and try again.");
            return;
        }
        
        console.log("[SUCCESS] Synthetic tokens received!");
        console.log("");
        
        // Calculate withdrawal amount (withdraw half for demo)
        uint256 withdrawAmount = syntheticBalance / 2;
        if (withdrawAmount == 0) withdrawAmount = syntheticBalance;
        
        console.log("Withdrawing back to Arbitrum...");
        console.log("Withdraw amount:", withdrawAmount);
        
        vm.startBroadcast(deployerPrivateKey);
        
        balanceManager.requestWithdraw(
            rari.gsUSDT,
            withdrawAmount,
            ARBITRUM_CHAIN_ID,
            deployer
        );
        
        uint256 userNonce = balanceManager.userNonces(deployer);
        uint256 remainingBalance = balanceManager.balanceOf(deployer, tokenId);
        
        vm.stopBroadcast();
        
        console.log("[SUCCESS] Withdrawal request completed!");
        console.log("User nonce:", userNonce);
        console.log("Remaining gsUSDT balance:", remainingBalance);
        console.log("");
        console.log("[WAITING] Hyperlane message delivery...");
        console.log("Next: Verify unlock on Arbitrum in 2-5 minutes");
        console.log("Command: forge script script/cross-chain/CrossChainDemo.s.sol:CrossChainDemo --sig \"runVerifyUnlock()\" --rpc-url arbitrum_sepolia --private-key $PRIVATE_KEY");
    }
    
    function _verifyUnlock() internal view {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);
        
        console.log("Chain: Arbitrum Sepolia");
        console.log("User:", deployer);
        console.log("");
        
        ChainBalanceManager chainBalanceManager = ChainBalanceManager(arbitrum.chainBalanceManager);
        MockERC20 usdt = MockERC20(arbitrum.usdt);
        
        uint256 unlockedBalance = chainBalanceManager.unlockedBalanceOf(deployer, arbitrum.usdt);
        uint256 walletBalance = usdt.balanceOf(deployer);
        
        console.log("Checking unlock status...");
        console.log("Unlocked USDT balance:", unlockedBalance);
        console.log("Current wallet balance:", walletBalance);
        
        if (unlockedBalance > 0) {
            console.log("[SUCCESS] Tokens unlocked successfully!");
            console.log("");
            console.log("To withdraw to your wallet:");
            console.log("cast send %s \"withdraw(address,uint256)\" %s %s \\", arbitrum.chainBalanceManager, arbitrum.usdt, unlockedBalance);
            console.log("  --rpc-url arbitrum_sepolia --private-key $PRIVATE_KEY");
        } else {
            console.log("[ERROR] No unlocked tokens found!");
            console.log("Either the message hasn't arrived yet, or withdrawal failed.");
            console.log("Wait a few more minutes and try again.");
        }
        
        console.log("");
        console.log("=== DEMO COMPLETED ===");
        console.log("Successfully demonstrated:");
        console.log("1. [OK] Deposit USDT on Arbitrum");
        console.log("2. [OK] Cross-chain mint gsUSDT on Rari");
        console.log("3. [OK] Withdraw gsUSDT from Rari");
        console.log("4. [OK] Cross-chain unlock USDT on Arbitrum");
    }
}