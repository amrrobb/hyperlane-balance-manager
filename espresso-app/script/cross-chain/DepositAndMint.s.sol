// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {ChainBalanceManager} from "../../src/ChainBalanceManager.sol";
import {BalanceManager} from "../../src/BalanceManager.sol";
import {MockERC20} from "../../src/mock/MockERC20.sol";
import {SyntheticToken} from "../../src/SyntheticToken.sol";

/**
 * @title Deposit and Mint Cross-Chain Flow
 * @dev Demonstrates how to deposit tokens on source chain and mint synthetic tokens on Rari
 * 
 * Usage: forge script script/cross-chain/DepositAndMint.s.sol --rpc-url $ARBITRUM_SEPOLIA_RPC --broadcast --private-key $PRIVATE_KEY
 */
contract DepositAndMintScript is Script {
    // Deployed contract addresses
    address constant ARBITRUM_CHAIN_BALANCE_MANAGER = 0x3045d3F470DC234909fe385c6432C33B1Bf83142;
    address constant ARBITRUM_USDT = 0x5eafC52D170ff391D41FBA99A7e91b9c4D49929a;
    address constant RARI_BALANCE_MANAGER = 0x6B40180257ff6a4be782db5D847d125d3dbf6967;
    address constant RARI_GS_USDT = 0xdc24D265fd29597d29A2bC6311614B1e06a12687;
    
    uint32 constant ARBITRUM_CHAIN_ID = 421614;
    uint32 constant RARI_CHAIN_ID = 1918988905;
    
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);
        
        console.log("=== GTX Cross-Chain Deposit & Mint Flow ===");
        console.log("Deployer:", deployer);
        console.log("Source Chain: Arbitrum Sepolia (Chain ID: %s)", ARBITRUM_CHAIN_ID);
        console.log("Destination Chain: Rari Testnet (Chain ID: %s)", RARI_CHAIN_ID);
        console.log("");
        
        // Start broadcasting transactions
        vm.startBroadcast(deployerPrivateKey);
        
        // Step 1: Setup on Arbitrum Sepolia
        console.log("Step 1: Setting up on Arbitrum Sepolia...");
        ChainBalanceManager chainBalanceManager = ChainBalanceManager(ARBITRUM_CHAIN_BALANCE_MANAGER);
        MockERC20 usdt = MockERC20(ARBITRUM_USDT);
        
        // Check and mint USDT if needed
        uint256 userBalance = usdt.balanceOf(deployer);
        uint256 depositAmount = 100 * 10**6; // 100 USDT
        
        console.log("Current USDT balance:", userBalance);
        
        if (userBalance < depositAmount) {
            console.log("Minting %s USDT tokens...", depositAmount);
            usdt.mint(deployer, depositAmount);
            console.log("New USDT balance:", usdt.balanceOf(deployer));
        }
        
        // Step 2: Approve ChainBalanceManager to spend USDT
        console.log("");
        console.log("Step 2: Approving ChainBalanceManager to spend USDT...");
        usdt.approve(ARBITRUM_CHAIN_BALANCE_MANAGER, depositAmount);
        console.log("Approved %s USDT", depositAmount);
        
        // Step 3: Deposit USDT to ChainBalanceManager
        console.log("");
        console.log("Step 3: Depositing USDT to ChainBalanceManager...");
        chainBalanceManager.deposit(ARBITRUM_USDT, depositAmount);
        
        uint256 deposited = chainBalanceManager.balanceOf(deployer, ARBITRUM_USDT);
        console.log("Deposited amount:", deposited);
        
        // Step 4: Bridge to synthetic tokens (cross-chain message)
        console.log("");
        console.log("Step 4: Bridging to synthetic tokens on Rari...");
        console.log("This will send a cross-chain message via Hyperlane");
        
        chainBalanceManager.bridgeToSynthetic(ARBITRUM_USDT, depositAmount);
        
        uint256 userNonce = chainBalanceManager.userNonces(deployer);
        console.log("Bridge transaction sent!");
        console.log("User nonce:", userNonce);
        console.log("");
        
        vm.stopBroadcast();
        
        // Step 5: Information about verification on Rari
        console.log("=== Next Steps ===");
        console.log("1. Wait for Hyperlane message delivery (usually 1-5 minutes)");
        console.log("2. Check synthetic token balance on Rari:");
        console.log("   - Contract: %s", RARI_GS_USDT);
        console.log("   - Use: cast call %s \"balanceOf(address)\" %s --rpc-url $RARI_TESTNET_RPC", RARI_BALANCE_MANAGER, deployer);
        console.log("3. Or use the verification script:");
        console.log("   - forge script script/cross-chain/VerifyBalance.s.sol --rpc-url $RARI_TESTNET_RPC");
        console.log("");
        console.log("=== Transaction Summary ===");
        console.log("- Source: Deposited %s USDT on Arbitrum", depositAmount);
        console.log("- Destination: Will receive %s gsUSDT on Rari", depositAmount);
        console.log("- Cross-chain message sent via Hyperlane mailbox");
        console.log("- User can now trade synthetic tokens on Rari");
    }
}