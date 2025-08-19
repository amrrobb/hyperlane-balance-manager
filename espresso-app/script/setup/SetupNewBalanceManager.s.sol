// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {BalanceManager} from "../../src/BalanceManager.sol";
import {ChainBalanceManager} from "../../src/ChainBalanceManager.sol";

/**
 * @title Setup New BalanceManager
 * @dev Configure the new BalanceManager with all source chains and update ChainBalanceManagers
 * 
 * This script:
 * 1. Configures source chains in the new BalanceManager
 * 2. Updates all ChainBalanceManagers to point to the new BalanceManager
 * 3. Updates token mappings to use new synthetic token addresses
 * 
 * Usage:
 * forge script script/setup/SetupNewBalanceManager.s.sol:SetupNewBalanceManager --broadcast
 */
contract SetupNewBalanceManager is Script {
    // NEW ADDRESSES from deployment
    address constant NEW_BALANCE_MANAGER = 0xDf997311A013F15Df5264172f3a448B14917CFE8;
    address constant NEW_GS_USDT = 0x8bA339dDCC0c7140dC6C2E268ee37bB308cd4C68;
    address constant NEW_GS_WETH = 0xC7A1777e80982E01e07406e6C6E8B30F5968F836;
    address constant NEW_GS_WBTC = 0x996BB75Aa83EAF0Ee2916F3fb372D16520A99eEF;
    
    // Chain configurations
    uint32 constant RARI_DOMAIN = 1918988905;
    uint32 constant ARBITRUM_DOMAIN = 421614;
    uint32 constant RISE_DOMAIN = 11155931;
    uint32 constant APPCHAIN_DOMAIN = 4661;
    
    // ChainBalanceManager addresses
    address constant ARBITRUM_CHAIN_BALANCE_MANAGER = 0x3045d3F470DC234909fe385c6432C33B1Bf83142;
    address constant RISE_CHAIN_BALANCE_MANAGER = 0xdd7bFBE108A6D22a0f809391291462EafCd9DC98;
    address constant APPCHAIN_CHAIN_BALANCE_MANAGER = 0xDD239eD29C963B4acf8092bf43842208F9c2A51a;
    
    // Source token addresses
    address constant ARBITRUM_USDT = 0x5eafC52D170ff391D41FBA99A7e91b9c4D49929a;
    address constant ARBITRUM_WETH = 0x6B4C6C7521B3Ed61a9fA02E926b73D278B2a6ca7;
    address constant ARBITRUM_WBTC = 0x24E55f604FF98a03B9493B53bA3ddEbD7d02733A;
    
    address constant RISE_USDT = 0x7A82c3054ACD15135BD41e054f0A45124Ef75b79;
    address constant RISE_WETH = 0x069387692E78638FaB64a485907eB8923e49685D;
    address constant RISE_WBTC = 0x78910F83C294a6056ACe2066F33136Fb97aC0f43;
    
    address constant APPCHAIN_USDT = 0x1362Dd75d8F1579a0Ebd62DF92d8F3852C3a7516;
    address constant APPCHAIN_WETH = 0x02950119C4CCD1993f7938A55B8Ab8384C3CcE4F;
    address constant APPCHAIN_WBTC = 0xb2e9Eabb827b78e2aC66bE17327603778D117d18;
    
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        
        console.log("=== Setting Up New BalanceManager ===");
        console.log("New BalanceManager:", NEW_BALANCE_MANAGER);
        console.log("Deployer:", vm.addr(deployerPrivateKey));
        console.log("");
        
        // Setup on Rari testnet
        _setupRariBalanceManager(deployerPrivateKey);
        
        // Update Arbitrum ChainBalanceManager
        _updateArbitrumChainBalanceManager(deployerPrivateKey);
        
        // Update Rise ChainBalanceManager  
        _updateRiseChainBalanceManager(deployerPrivateKey);
        
        // Update Appchain ChainBalanceManager
        _updateAppchainChainBalanceManager(deployerPrivateKey);
        
        console.log("");
        console.log("[SUCCESS] Setup Complete!");
        console.log("All contracts are now configured with the new BalanceManager");
        console.log("Ready for cross-chain message testing!");
    }
    
    function _setupRariBalanceManager(uint256 privateKey) internal {
        console.log("Configuring BalanceManager on Rari...");
        
        vm.createSelectFork("https://rari.caff.testnet.espresso.network");
        vm.startBroadcast(privateKey);
        
        BalanceManager balanceManager = BalanceManager(NEW_BALANCE_MANAGER);
        
        // Add source chains
        console.log("Adding Arbitrum Sepolia...");
        balanceManager.addSupportedChain(ARBITRUM_DOMAIN, ARBITRUM_CHAIN_BALANCE_MANAGER);
        
        console.log("Adding Rise Sepolia...");
        balanceManager.addSupportedChain(RISE_DOMAIN, RISE_CHAIN_BALANCE_MANAGER);
        
        console.log("Adding Appchain Testnet...");
        balanceManager.addSupportedChain(APPCHAIN_DOMAIN, APPCHAIN_CHAIN_BALANCE_MANAGER);
        
        vm.stopBroadcast();
        console.log("[OK] BalanceManager configured");
    }
    
    function _updateArbitrumChainBalanceManager(uint256 privateKey) internal {
        console.log("Updating Arbitrum ChainBalanceManager...");
        
        vm.createSelectFork("https://sepolia-rollup.arbitrum.io/rpc");
        vm.startBroadcast(privateKey);
        
        ChainBalanceManager chainBalanceManager = ChainBalanceManager(ARBITRUM_CHAIN_BALANCE_MANAGER);
        
        // Update destination
        chainBalanceManager.setDestinationConfig(RARI_DOMAIN, NEW_BALANCE_MANAGER);
        
        // Update token mappings (clear old ones by adding new ones)
        chainBalanceManager.addToken(ARBITRUM_USDT, NEW_GS_USDT);
        chainBalanceManager.addToken(ARBITRUM_WETH, NEW_GS_WETH);
        chainBalanceManager.addToken(ARBITRUM_WBTC, NEW_GS_WBTC);
        
        vm.stopBroadcast();
        console.log("[OK] Arbitrum updated");
    }
    
    function _updateRiseChainBalanceManager(uint256 privateKey) internal {
        console.log("Updating Rise ChainBalanceManager...");
        
        vm.createSelectFork("https://testnet.rpc.risescan.org");
        vm.startBroadcast(privateKey);
        
        ChainBalanceManager chainBalanceManager = ChainBalanceManager(RISE_CHAIN_BALANCE_MANAGER);
        
        // Update destination
        chainBalanceManager.setDestinationConfig(RARI_DOMAIN, NEW_BALANCE_MANAGER);
        
        // Update token mappings
        chainBalanceManager.addToken(RISE_USDT, NEW_GS_USDT);
        chainBalanceManager.addToken(RISE_WETH, NEW_GS_WETH);
        chainBalanceManager.addToken(RISE_WBTC, NEW_GS_WBTC);
        
        vm.stopBroadcast();
        console.log("[OK] Rise updated");
    }
    
    function _updateAppchainChainBalanceManager(uint256 privateKey) internal {
        console.log("Updating Appchain ChainBalanceManager...");
        
        vm.createSelectFork("https://appchain.caff.testnet.espresso.network");
        vm.startBroadcast(privateKey);
        
        ChainBalanceManager chainBalanceManager = ChainBalanceManager(APPCHAIN_CHAIN_BALANCE_MANAGER);
        
        // Update destination
        chainBalanceManager.setDestinationConfig(RARI_DOMAIN, NEW_BALANCE_MANAGER);
        
        // Update token mappings
        chainBalanceManager.addToken(APPCHAIN_USDT, NEW_GS_USDT);
        chainBalanceManager.addToken(APPCHAIN_WETH, NEW_GS_WETH);
        chainBalanceManager.addToken(APPCHAIN_WBTC, NEW_GS_WBTC);
        
        vm.stopBroadcast();
        console.log("[OK] Appchain updated");
    }
}