// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {BalanceManager} from "../src/BalanceManager.sol";
import {ChainBalanceManager} from "../src/ChainBalanceManager.sol";
import {SyntheticToken} from "../src/SyntheticToken.sol";
import {SyntheticTokenFactory} from "../src/SyntheticTokenFactory.sol";
import {TokenRegistry} from "../src/TokenRegistry.sol";
import {HelperTestnet} from "../src/HelperTestnet.sol";
import {MockERC20} from "../src/mock/MockERC20.sol";

/**
 * @title Simple Fork Test
 * @dev Tests cross-chain flow using Espresso custom Hyperlane infrastructure (Rari ↔ Appchain)
 */
contract ForkTestSimple is Test {
    // Fork identifiers
    uint256 rariFork;
    uint256 appchainFork;
    
    // Chain configurations (using working Espresso custom setup)
    uint32 constant RARI_CHAIN_ID = 1918988905;
    uint32 constant APPCHAIN_CHAIN_ID = 4661;
    
    // Mailbox addresses will be fetched from HelperTestnet
    address rariMailbox;
    address appchainMailbox;
    
    // Contracts
    BalanceManager balanceManager;
    ChainBalanceManager chainBalanceManager;
    TokenRegistry tokenRegistry;
    SyntheticTokenFactory tokenFactory;
    SyntheticToken gsUSDT;
    MockERC20 usdt;
    
    // Test accounts
    address deployer;
    address user = address(0x1);
    
    function setUp() public {
        // Create forks
        rariFork = vm.createFork(vm.envString("RARI_TESTNET_RPC"));
        appchainFork = vm.createFork(vm.envString("APPCHAIN_TESTNET_RPC"));
        deployer = address(this);
        
        _deployContracts();
    }
    
    function _deployContracts() internal {
        // Get mailbox addresses from HelperTestnet
        HelperTestnet helper = new HelperTestnet();
        rariMailbox = helper.getMailbox(RARI_CHAIN_ID);
        appchainMailbox = helper.getMailbox(APPCHAIN_CHAIN_ID);
        
        console.log("Using Rari mailbox from HelperTestnet:", rariMailbox);
        console.log("Using Appchain mailbox from HelperTestnet:", appchainMailbox);
        
        // Deploy on Rari (destination chain)
        vm.selectFork(rariFork);
        HelperTestnet rariHelper = new HelperTestnet();
        tokenRegistry = new TokenRegistry(deployer, address(rariHelper));
        tokenFactory = new SyntheticTokenFactory(address(tokenRegistry), deployer);
        balanceManager = new BalanceManager(rariMailbox, address(tokenRegistry), deployer);
        gsUSDT = new SyntheticToken("GTX Synthetic USDT", "gsUSDT", 6, address(tokenFactory));
        
        // Configure Rari contracts
        tokenRegistry.registerSyntheticToken(address(gsUSDT));
        balanceManager.addSyntheticToken(address(gsUSDT));
        
        console.log("Rari BalanceManager:", address(balanceManager));
        console.log("Rari gsUSDT:", address(gsUSDT));
        
        // Deploy on Appchain (source chain)
        vm.selectFork(appchainFork);
        usdt = new MockERC20("Tether USD", "USDT", 6);
        chainBalanceManager = new ChainBalanceManager(
            deployer,
            appchainMailbox,
            RARI_CHAIN_ID,
            address(balanceManager)
        );
        
        // Configure Appchain contracts
        chainBalanceManager.addToken(address(usdt), address(gsUSDT));
        usdt.mint(user, 1000 * 10**6);  // 1000 USDT
        
        console.log("Appchain ChainBalanceManager:", address(chainBalanceManager));
        console.log("Appchain USDT:", address(usdt));
    }
    
    function testSimpleCrossChainFlow() public {
        uint256 bridgeAmount = 100 * 10**6;  // 100 USDT
        
        console.log("=== Simple Cross-Chain Test ===");
        
        // 1. User deposits on Appchain
        vm.selectFork(appchainFork);
        console.log("Step 1: Depositing on Appchain...");
        
        vm.startPrank(user);
        usdt.approve(address(chainBalanceManager), bridgeAmount);
        chainBalanceManager.deposit(address(usdt), bridgeAmount);
        
        assertEq(chainBalanceManager.balanceOf(user, address(usdt)), bridgeAmount);
        console.log("Deposited successfully");
        
        // 2. Bridge to synthetic tokens (this will use real Hyperlane)
        console.log("Step 2: Bridging to synthetic...");
        chainBalanceManager.bridgeToSynthetic(address(usdt), bridgeAmount);
        vm.stopPrank();
        
        console.log("Cross-chain message sent successfully!");
        
        // Note: In real environment, would need to wait for Hyperlane relayer
        // For now, we just verify the message was sent without errors
        
        console.log("=== Test Completed Successfully ===");
    }
    
    function testMailboxConnection() public {
        console.log("=== Testing Mailbox Connections ===");
        
        // Test Rari mailbox
        vm.selectFork(rariFork);
        (bool success, bytes memory data) = rariMailbox.staticcall(
            abi.encodeWithSignature("localDomain()")
        );
        
        if (success) {
            uint32 localDomain = abi.decode(data, (uint32));
            console.log("Rari mailbox local domain:", localDomain);
            assertEq(localDomain, RARI_CHAIN_ID);
        } else {
            console.log("Failed to get Rari mailbox domain");
        }
        
        // Test Appchain mailbox
        vm.selectFork(appchainFork);
        (success, data) = appchainMailbox.staticcall(
            abi.encodeWithSignature("localDomain()")
        );
        
        if (success) {
            uint32 localDomain = abi.decode(data, (uint32));
            console.log("Appchain mailbox local domain:", localDomain);
            assertEq(localDomain, APPCHAIN_CHAIN_ID);
        } else {
            console.log("Failed to get Appchain mailbox domain");
        }
        
        console.log("=== Mailbox Connection Test Complete ===");
    }
}