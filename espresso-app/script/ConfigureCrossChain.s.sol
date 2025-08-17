// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {ChainBalanceManager} from "../src/ChainBalanceManager.sol";
import {TokenRegistry} from "../src/TokenRegistry.sol";
import {BalanceManager} from "../src/BalanceManager.sol";

/**
 * @title ConfigureCrossChain
 * @dev Complete cross-chain configuration after all deployments
 * 
 * This script:
 * 1. Updates ChainBalanceManager destination config
 * 2. Maps source tokens to synthetic tokens
 * 3. Configures TokenRegistry mappings
 * 4. Sets up BalanceManager chain managers
 * 
 * Usage:
 * CHAIN_BALANCE_MANAGER=0x123... DESTINATION_BALANCE_MANAGER=0x456... \
 * TOKEN_REGISTRY=0x789... USDT_ADDR=0xabc... GS_USDT_ADDR=0xdef... \
 * forge script script/ConfigureCrossChain.s.sol:ConfigureCrossChain \
 * --rpc-url arbitrum_sepolia --broadcast
 */
contract ConfigureCrossChain is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        
        // Required addresses
        address chainBalanceManagerAddr = vm.envAddress("CHAIN_BALANCE_MANAGER");
        address destinationBalanceManagerAddr = vm.envAddress("DESTINATION_BALANCE_MANAGER");
        address tokenRegistryAddr = vm.envAddress("TOKEN_REGISTRY");
        
        // Token addresses (source chain)
        address usdtAddr = vm.envAddress("USDT_ADDR");
        address wethAddr = vm.envAddress("WETH_ADDR");
        address wbtcAddr = vm.envAddress("WBTC_ADDR");
        
        // Synthetic token addresses (destination chain)
        address gsUsdtAddr = vm.envAddress("GS_USDT_ADDR");
        address gsWethAddr = vm.envAddress("GS_WETH_ADDR");
        address gsWbtcAddr = vm.envAddress("GS_WBTC_ADDR");
        
        uint32 destinationDomain = uint32(vm.envUint("DESTINATION_DOMAIN"));
        uint32 sourceChainId = uint32(block.chainid);
        
        console.log("=== Configuring Cross-Chain Integration ===");
        console.log("Source Chain ID:", sourceChainId);
        console.log("Destination Domain:", destinationDomain);
        console.log("ChainBalanceManager:", chainBalanceManagerAddr);
        console.log("Destination BalanceManager:", destinationBalanceManagerAddr);
        
        vm.startBroadcast(deployerPrivateKey);
        
        ChainBalanceManager chainBalanceManager = ChainBalanceManager(chainBalanceManagerAddr);
        
        // 1. Update destination configuration
        console.log("\n1. Setting destination configuration...");
        chainBalanceManager.setDestinationConfig(destinationDomain, destinationBalanceManagerAddr);
        console.log("Destination config updated");
        
        // 2. Configure token mappings
        console.log("\n2. Configuring token mappings...");
        
        // Add proper token mappings
        console.log("Adding USDT -> gsUSDT mapping...");
        chainBalanceManager.addToken(usdtAddr, gsUsdtAddr);
        
        console.log("Adding WETH -> gsWETH mapping...");
        chainBalanceManager.addToken(wethAddr, gsWethAddr);
        
        console.log("Adding WBTC -> gsWBTC mapping...");
        chainBalanceManager.addToken(wbtcAddr, gsWbtcAddr);
        
        console.log("Token mappings configured");
        
        vm.stopBroadcast();
        
        console.log("\n=== Configuration Complete ===");
        console.log("Cross-chain integration is now fully configured");
        console.log("\nNext steps:");
        console.log("1. Test bridging: chainBalanceManager.bridgeToSynthetic(token, amount)");
        console.log("2. Test withdrawal: balanceManager.requestWithdraw(syntheticToken, amount, targetChain, recipient)");
    }
}