// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {TokenRegistry} from "../../src/TokenRegistry.sol";
import {BalanceManager} from "../../src/BalanceManager.sol";

contract RegisterTokens is Script {
    address constant TOKEN_REGISTRY = 0x13013075DFc0793f2C6E258d9a3c40881E6DA43F;
    address constant BALANCE_MANAGER = 0xDf997311A013F15Df5264172f3a448B14917CFE8;
    address constant GS_USDT = 0x8bA339dDCC0c7140dC6C2E268ee37bB308cd4C68;
    
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        
        vm.createSelectFork("https://rari.caff.testnet.espresso.network");
        vm.startBroadcast(deployerPrivateKey);
        
        TokenRegistry tokenRegistry = TokenRegistry(TOKEN_REGISTRY);
        BalanceManager balanceManager = BalanceManager(BALANCE_MANAGER);
        
        console.log("=== Manual Token Registration ===");
        
        // Register in TokenRegistry
        tokenRegistry.registerSyntheticToken(GS_USDT);
        console.log("  [OK] Registered gsUSDT in TokenRegistry");
        
        // Add to BalanceManager  
        balanceManager.addSyntheticToken(GS_USDT);
        console.log("  [OK] Added gsUSDT to BalanceManager");
        
        vm.stopBroadcast();
        
        console.log("[SUCCESS] gsUSDT fully registered!");
    }
}