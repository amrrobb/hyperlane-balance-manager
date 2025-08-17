// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {ChainBalanceManager} from "../src/ChainBalanceManager.sol";

/**
 * @title ConfigureChainBalanceManager
 * @dev Updates ChainBalanceManager with destination BalanceManager address and token mappings
 * 
 * Usage:
 * CHAIN_BALANCE_MANAGER=0x123... DESTINATION_BALANCE_MANAGER=0x456... DESTINATION_DOMAIN=1918988905 \
 * forge script script/ConfigureChainBalanceManager.s.sol:ConfigureChainBalanceManager \
 * --rpc-url arbitrum_sepolia --broadcast
 */
contract ConfigureChainBalanceManager is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address chainBalanceManagerAddr = vm.envAddress("CHAIN_BALANCE_MANAGER");
        address destinationBalanceManagerAddr = vm.envAddress("DESTINATION_BALANCE_MANAGER");
        uint32 destinationDomain = uint32(vm.envUint("DESTINATION_DOMAIN"));
        
        console.log("=== Configuring ChainBalanceManager ===");
        console.log("ChainBalanceManager:", chainBalanceManagerAddr);
        console.log("Destination BalanceManager:", destinationBalanceManagerAddr);
        console.log("Destination Domain:", destinationDomain);
        
        vm.startBroadcast(deployerPrivateKey);
        
        ChainBalanceManager chainBalanceManager = ChainBalanceManager(chainBalanceManagerAddr);
        
        // Update destination BalanceManager address
        console.log("\n1. Setting destination receiver address...");
        chainBalanceManager.setDestinationConfig(destinationDomain, destinationBalanceManagerAddr);
        console.log("Destination receiver updated successfully");
        
        // Optional: Get token addresses from environment and configure mappings
        // You can uncomment these if you want to set token mappings in the same script
        /*
        address usdtAddr = vm.envOr("USDT_ADDRESS", address(0));
        address gsUsdtAddr = vm.envOr("GS_USDT_ADDRESS", address(0));
        
        if (usdtAddr != address(0) && gsUsdtAddr != address(0)) {
            console.log("\n2. Adding USDT -> gsUSDT mapping...");
            chainBalanceManager.addToken(usdtAddr, gsUsdtAddr);
            console.log("USDT mapping added");
        }
        */
        
        vm.stopBroadcast();
        
        console.log("\n=== Configuration Complete ===");
        console.log("ChainBalanceManager is now configured with destination receiver");
    }
}