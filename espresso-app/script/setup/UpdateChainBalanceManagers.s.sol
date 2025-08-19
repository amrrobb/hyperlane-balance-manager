// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {ChainBalanceManager} from "../../src/ChainBalanceManager.sol";

/**
 * @title Update ChainBalanceManagers
 * @dev Update all ChainBalanceManagers to point to the new BalanceManager
 */
contract UpdateChainBalanceManagers is Script {
    // NEW ADDRESSES from deployment
    address constant NEW_BALANCE_MANAGER = 0xDf997311A013F15Df5264172f3a448B14917CFE8;
    
    // Chain configurations
    uint32 constant RARI_DOMAIN = 1918988905;
    
    // ChainBalanceManager addresses
    address constant ARBITRUM_CHAIN_BALANCE_MANAGER = 0x3045d3F470DC234909fe385c6432C33B1Bf83142;
    address constant RISE_CHAIN_BALANCE_MANAGER = 0xdd7bFBE108A6D22a0f809391291462EafCd9DC98;
    address constant APPCHAIN_CHAIN_BALANCE_MANAGER = 0xDD239eD29C963B4acf8092bf43842208F9c2A51a;
    
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        
        console.log("=== Updating ChainBalanceManagers ===");
        console.log("New BalanceManager:", NEW_BALANCE_MANAGER);
        console.log("");
        
        // Update Arbitrum
        _updateArbitrum(deployerPrivateKey);
        
        // Update Rise
        _updateRise(deployerPrivateKey);
        
        // Update Appchain
        _updateAppchain(deployerPrivateKey);
        
        console.log("");
        console.log("[SUCCESS] All ChainBalanceManagers updated!");
    }
    
    function _updateArbitrum(uint256 privateKey) internal {
        console.log("Updating Arbitrum destination...");
        
        vm.createSelectFork("https://sepolia-rollup.arbitrum.io/rpc");
        vm.startBroadcast(privateKey);
        
        ChainBalanceManager(ARBITRUM_CHAIN_BALANCE_MANAGER)
            .setDestinationConfig(RARI_DOMAIN, NEW_BALANCE_MANAGER);
        
        vm.stopBroadcast();
        console.log("[OK] Arbitrum updated");
    }
    
    function _updateRise(uint256 privateKey) internal {
        console.log("Updating Rise destination...");
        
        vm.createSelectFork("https://testnet.rpc.risescan.org");
        vm.startBroadcast(privateKey);
        
        ChainBalanceManager(RISE_CHAIN_BALANCE_MANAGER)
            .setDestinationConfig(RARI_DOMAIN, NEW_BALANCE_MANAGER);
        
        vm.stopBroadcast();
        console.log("[OK] Rise updated");
    }
    
    function _updateAppchain(uint256 privateKey) internal {
        console.log("Updating Appchain destination...");
        
        vm.createSelectFork("https://appchain.caff.testnet.espresso.network");
        vm.startBroadcast(privateKey);
        
        ChainBalanceManager(APPCHAIN_CHAIN_BALANCE_MANAGER)
            .setDestinationConfig(RARI_DOMAIN, NEW_BALANCE_MANAGER);
        
        vm.stopBroadcast();
        console.log("[OK] Appchain updated");
    }
}