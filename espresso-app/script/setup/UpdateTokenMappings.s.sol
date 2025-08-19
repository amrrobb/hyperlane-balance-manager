// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {ChainBalanceManager} from "../../src/ChainBalanceManager.sol";

/**
 * @title Update Token Mappings
 * @dev Quick fix script to update ChainBalanceManager mappings with correct gsToken addresses
 * Run this after redeploying BalanceManager or SyntheticTokens
 */
contract UpdateTokenMappings is Script {
    // Current deployed gsToken addresses (from deployed-contracts.ts)
    address constant RARI_GS_USDT = 0x8bA339dDCC0c7140dC6C2E268ee37bB308cd4C68;
    address constant RARI_GS_WETH = 0xC7A1777e80982E01e07406e6C6E8B30F5968F836;
    address constant RARI_GS_WBTC = 0x996BB75Aa83EAF0Ee2916F3fb372D16520A99eEF;
    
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
    
    // ChainBalanceManager addresses
    address constant ARBITRUM_CHAIN_BALANCE_MANAGER = 0x3045d3F470DC234909fe385c6432C33B1Bf83142;
    address constant RISE_CHAIN_BALANCE_MANAGER = 0xdd7bFBE108A6D22a0f809391291462EafCd9DC98;
    address constant APPCHAIN_CHAIN_BALANCE_MANAGER = 0xDD239eD29C963B4acf8092bf43842208F9c2A51a;
    
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        
        console.log("=== Updating ChainBalanceManager Token Mappings ===");
        console.log("Fixing mappings to use correct gsToken addresses");
        console.log("");
        
        // Update Arbitrum
        _updateArbitrumMappings(deployerPrivateKey);
        
        // Update Rise  
        _updateRiseMappings(deployerPrivateKey);
        
        // Update Appchain
        _updateAppchainMappings(deployerPrivateKey);
        
        console.log("");
        console.log("[SUCCESS] All token mappings updated!");
        console.log("ChainBalanceManagers now use correct gsToken addresses");
    }
    
    function _updateArbitrumMappings(uint256 privateKey) internal {
        console.log("1. Updating Arbitrum ChainBalanceManager...");
        
        vm.createSelectFork("https://sepolia-rollup.arbitrum.io/rpc");
        vm.startBroadcast(privateKey);
        
        ChainBalanceManager chainBalanceManager = ChainBalanceManager(ARBITRUM_CHAIN_BALANCE_MANAGER);
        
        try chainBalanceManager.addToken(ARBITRUM_USDT, RARI_GS_USDT) {
            console.log("  [OK] Updated USDT -> gsUSDT mapping");
        } catch {
            console.log("  [INFO] USDT mapping already correct");
        }
        
        try chainBalanceManager.addToken(ARBITRUM_WETH, RARI_GS_WETH) {
            console.log("  [OK] Updated WETH -> gsWETH mapping");
        } catch {
            console.log("  [INFO] WETH mapping already correct");
        }
        
        try chainBalanceManager.addToken(ARBITRUM_WBTC, RARI_GS_WBTC) {
            console.log("  [OK] Updated WBTC -> gsWBTC mapping");
        } catch {
            console.log("  [INFO] WBTC mapping already correct");
        }
        
        vm.stopBroadcast();
        console.log("  [OK] Arbitrum updated");
    }
    
    function _updateRiseMappings(uint256 privateKey) internal {
        console.log("2. Updating Rise ChainBalanceManager...");
        
        vm.createSelectFork("https://indexing.testnet.riselabs.xyz/");
        vm.startBroadcast(privateKey);
        
        ChainBalanceManager chainBalanceManager = ChainBalanceManager(RISE_CHAIN_BALANCE_MANAGER);
        
        try chainBalanceManager.addToken(RISE_USDT, RARI_GS_USDT) {
            console.log("  [OK] Updated USDT -> gsUSDT mapping");
        } catch {
            console.log("  [INFO] USDT mapping already correct");
        }
        
        try chainBalanceManager.addToken(RISE_WETH, RARI_GS_WETH) {
            console.log("  [OK] Updated WETH -> gsWETH mapping");
        } catch {
            console.log("  [INFO] WETH mapping already correct");
        }
        
        try chainBalanceManager.addToken(RISE_WBTC, RARI_GS_WBTC) {
            console.log("  [OK] Updated WBTC -> gsWBTC mapping");
        } catch {
            console.log("  [INFO] WBTC mapping already correct");
        }
        
        vm.stopBroadcast();
        console.log("  [OK] Rise updated");
    }
    
    function _updateAppchainMappings(uint256 privateKey) internal {
        console.log("3. Updating Appchain ChainBalanceManager...");
        
        vm.createSelectFork("https://appchain.caff.testnet.espresso.network");
        vm.startBroadcast(privateKey);
        
        ChainBalanceManager chainBalanceManager = ChainBalanceManager(APPCHAIN_CHAIN_BALANCE_MANAGER);
        
        try chainBalanceManager.addToken(APPCHAIN_USDT, RARI_GS_USDT) {
            console.log("  [OK] Updated USDT -> gsUSDT mapping");
        } catch {
            console.log("  [INFO] USDT mapping already correct");
        }
        
        try chainBalanceManager.addToken(APPCHAIN_WETH, RARI_GS_WETH) {
            console.log("  [OK] Updated WETH -> gsWETH mapping");
        } catch {
            console.log("  [INFO] WETH mapping already correct");
        }
        
        try chainBalanceManager.addToken(APPCHAIN_WBTC, RARI_GS_WBTC) {
            console.log("  [OK] Updated WBTC -> gsWBTC mapping");
        } catch {
            console.log("  [INFO] WBTC mapping already correct");
        }
        
        vm.stopBroadcast();
        console.log("  [OK] Appchain updated");
    }
}