// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {ChainBalanceManager} from "../../src/ChainBalanceManager.sol";

/**
 * @title Force Update Token Mappings
 * @dev Updates existing token mappings by calling updateTokenMapping instead of addToken
 */
contract ForceUpdateMappings is Script {
    // Current deployed gsToken addresses
    address constant RARI_GS_USDT = 0x8bA339dDCC0c7140dC6C2E268ee37bB308cd4C68;
    address constant RARI_GS_WETH = 0xC7A1777e80982E01e07406e6C6E8B30F5968F836;
    address constant RARI_GS_WBTC = 0x996BB75Aa83EAF0Ee2916F3fb372D16520A99eEF;
    
    // Source tokens
    address constant APPCHAIN_USDT = 0x1362Dd75d8F1579a0Ebd62DF92d8F3852C3a7516;
    address constant APPCHAIN_WETH = 0x02950119C4CCD1993f7938A55B8Ab8384C3CcE4F;
    address constant APPCHAIN_WBTC = 0xb2e9Eabb827b78e2aC66bE17327603778D117d18;
    
    // ChainBalanceManager
    address constant APPCHAIN_CHAIN_BALANCE_MANAGER = 0xDD239eD29C963B4acf8092bf43842208F9c2A51a;
    
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        
        console.log("=== Force Updating Appchain Token Mappings ===");
        
        vm.createSelectFork("https://appchain.caff.testnet.espresso.network");
        vm.startBroadcast(deployerPrivateKey);
        
        ChainBalanceManager chainBalanceManager = ChainBalanceManager(APPCHAIN_CHAIN_BALANCE_MANAGER);
        
        // Remove old USDT mapping, add new one
        chainBalanceManager.removeToken(APPCHAIN_USDT);
        chainBalanceManager.addToken(APPCHAIN_USDT, RARI_GS_USDT);
        console.log("  [OK] Force updated USDT -> gsUSDT mapping");
        
        // Update WETH
        chainBalanceManager.removeToken(APPCHAIN_WETH);  
        chainBalanceManager.addToken(APPCHAIN_WETH, RARI_GS_WETH);
        console.log("  [OK] Force updated WETH -> gsWETH mapping");
        
        // Update WBTC
        chainBalanceManager.removeToken(APPCHAIN_WBTC);
        chainBalanceManager.addToken(APPCHAIN_WBTC, RARI_GS_WBTC);
        console.log("  [OK] Force updated WBTC -> gsWBTC mapping");
        
        vm.stopBroadcast();
        
        console.log("[SUCCESS] All mappings force updated on Appchain!");
    }
}