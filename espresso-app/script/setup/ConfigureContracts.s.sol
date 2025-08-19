// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {BalanceManager} from "../../src/BalanceManager.sol";
import {ChainBalanceManager} from "../../src/ChainBalanceManager.sol";

/**
 * @title Configure Contracts
 * @dev Complete setup script for BalanceManager and ChainBalanceManager contracts
 * This script configures all mappings, whitelisted tokens, and cross-chain connections
 * 
 * Usage: forge script script/setup/ConfigureContracts.s.sol:ConfigureContracts --broadcast
 */
contract ConfigureContracts is Script {
    // Contract addresses from deployed-contracts.ts
    address constant RARI_BALANCE_MANAGER = 0xDf997311A013F15Df5264172f3a448B14917CFE8;
    address constant RARI_GS_USDT = 0x8bA339dDCC0c7140dC6C2E268ee37bB308cd4C68;
    address constant RARI_GS_WETH = 0xC7A1777e80982E01e07406e6C6E8B30F5968F836;
    address constant RARI_GS_WBTC = 0x996BB75Aa83EAF0Ee2916F3fb372D16520A99eEF;
    
    // Chain domains
    uint32 constant RARI_DOMAIN = 1918988905;
    uint32 constant ARBITRUM_DOMAIN = 421614;
    uint32 constant RISE_DOMAIN = 11155931;
    uint32 constant APPCHAIN_DOMAIN = 4661;
    
    // Arbitrum Sepolia
    address constant ARBITRUM_CHAIN_BALANCE_MANAGER = 0x3045d3F470DC234909fe385c6432C33B1Bf83142;
    address constant ARBITRUM_USDT = 0x5eafC52D170ff391D41FBA99A7e91b9c4D49929a;
    address constant ARBITRUM_WETH = 0x6B4C6C7521B3Ed61a9fA02E926b73D278B2a6ca7;
    address constant ARBITRUM_WBTC = 0x24E55f604FF98a03B9493B53bA3ddEbD7d02733A;
    
    // Rise Sepolia
    address constant RISE_CHAIN_BALANCE_MANAGER = 0xdd7bFBE108A6D22a0f809391291462EafCd9DC98;
    address constant RISE_USDT = 0x7A82c3054ACD15135BD41e054f0A45124Ef75b79;
    address constant RISE_WETH = 0x069387692E78638FaB64a485907eB8923e49685D;
    address constant RISE_WBTC = 0x78910F83C294a6056ACe2066F33136Fb97aC0f43;
    
    // Appchain Testnet
    address constant APPCHAIN_CHAIN_BALANCE_MANAGER = 0xDD239eD29C963B4acf8092bf43842208F9c2A51a;
    address constant APPCHAIN_USDT = 0x1362Dd75d8F1579a0Ebd62DF92d8F3852C3a7516;
    address constant APPCHAIN_WETH = 0x02950119C4CCD1993f7938A55B8Ab8384C3CcE4F;
    address constant APPCHAIN_WBTC = 0xb2e9Eabb827b78e2aC66bE17327603778D117d18;
    
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        
        console.log("=== Complete GTX Contract Configuration ===");
        console.log("This script configures all contracts for cross-chain operation");
        console.log("");
        
        // Step 1: Configure BalanceManager on Rari
        _configureBalanceManager(deployerPrivateKey);
        
        // Step 2: Configure ChainBalanceManagers on all source chains
        _configureArbitrumChainBalanceManager(deployerPrivateKey);
        _configureRiseChainBalanceManager(deployerPrivateKey);
        _configureAppchainChainBalanceManager(deployerPrivateKey);
        
        console.log("");
        console.log("[SUCCESS] All contracts configured!");
        console.log("Ready for cross-chain GTX operations!");
    }
    
    function _configureBalanceManager(uint256 privateKey) internal {
        console.log("1. Configuring BalanceManager on Rari...");
        
        vm.createSelectFork("https://rari.caff.testnet.espresso.network");
        vm.startBroadcast(privateKey);
        
        BalanceManager balanceManager = BalanceManager(RARI_BALANCE_MANAGER);
        
        // Add all synthetic tokens (if not already added)
        try balanceManager.addSyntheticToken(RARI_GS_USDT) {
            console.log("  [OK] Added gsUSDT");
        } catch {
            console.log("  [INFO] gsUSDT already added");
        }
        
        try balanceManager.addSyntheticToken(RARI_GS_WETH) {
            console.log("  [OK] Added gsWETH");
        } catch {
            console.log("  [INFO] gsWETH already added");
        }
        
        try balanceManager.addSyntheticToken(RARI_GS_WBTC) {
            console.log("  [OK] Added gsWBTC");
        } catch {
            console.log("  [INFO] gsWBTC already added");
        }
        
        // Add all supported chains
        try balanceManager.addSupportedChain(ARBITRUM_DOMAIN, ARBITRUM_CHAIN_BALANCE_MANAGER) {
            console.log("  [OK] Added Arbitrum Sepolia support");
        } catch {
            console.log("  [INFO] Arbitrum Sepolia already supported");
        }
        
        try balanceManager.addSupportedChain(RISE_DOMAIN, RISE_CHAIN_BALANCE_MANAGER) {
            console.log("  [OK] Added Rise Sepolia support");
        } catch {
            console.log("  [INFO] Rise Sepolia already supported");
        }
        
        try balanceManager.addSupportedChain(APPCHAIN_DOMAIN, APPCHAIN_CHAIN_BALANCE_MANAGER) {
            console.log("  [OK] Added Appchain Testnet support");
        } catch {
            console.log("  [INFO] Appchain Testnet already supported");
        }
        
        vm.stopBroadcast();
        console.log("  [OK] BalanceManager configured");
    }
    
    function _configureArbitrumChainBalanceManager(uint256 privateKey) internal {
        console.log("2. Configuring Arbitrum ChainBalanceManager...");
        
        vm.createSelectFork("https://sepolia-rollup.arbitrum.io/rpc");
        vm.startBroadcast(privateKey);
        
        ChainBalanceManager chainBalanceManager = ChainBalanceManager(ARBITRUM_CHAIN_BALANCE_MANAGER);
        
        // Set destination configuration
        chainBalanceManager.setDestinationConfig(RARI_DOMAIN, RARI_BALANCE_MANAGER);
        console.log("  [OK] Set destination to Rari");
        
        // Add token mappings
        try chainBalanceManager.addToken(ARBITRUM_USDT, RARI_GS_USDT) {
            console.log("  [OK] Added USDT -> gsUSDT mapping");
        } catch {
            console.log("  [INFO] USDT already mapped");
        }
        
        try chainBalanceManager.addToken(ARBITRUM_WETH, RARI_GS_WETH) {
            console.log("  [OK] Added WETH -> gsWETH mapping");
        } catch {
            console.log("  [INFO] WETH already mapped");
        }
        
        try chainBalanceManager.addToken(ARBITRUM_WBTC, RARI_GS_WBTC) {
            console.log("  [OK] Added WBTC -> gsWBTC mapping");
        } catch {
            console.log("  [INFO] WBTC already mapped");
        }
        
        vm.stopBroadcast();
        console.log("  [OK] Arbitrum configured");
    }
    
    function _configureRiseChainBalanceManager(uint256 privateKey) internal {
        console.log("3. Configuring Rise ChainBalanceManager...");
        
        vm.createSelectFork("https://indexing.testnet.riselabs.xyz/");
        vm.startBroadcast(privateKey);
        
        ChainBalanceManager chainBalanceManager = ChainBalanceManager(RISE_CHAIN_BALANCE_MANAGER);
        
        // Set destination configuration
        chainBalanceManager.setDestinationConfig(RARI_DOMAIN, RARI_BALANCE_MANAGER);
        console.log("  [OK] Set destination to Rari");
        
        // Add token mappings
        try chainBalanceManager.addToken(RISE_USDT, RARI_GS_USDT) {
            console.log("  [OK] Added USDT -> gsUSDT mapping");
        } catch {
            console.log("  [INFO] USDT already mapped");
        }
        
        try chainBalanceManager.addToken(RISE_WETH, RARI_GS_WETH) {
            console.log("  [OK] Added WETH -> gsWETH mapping");
        } catch {
            console.log("  [INFO] WETH already mapped");
        }
        
        try chainBalanceManager.addToken(RISE_WBTC, RARI_GS_WBTC) {
            console.log("  [OK] Added WBTC -> gsWBTC mapping");
        } catch {
            console.log("  [INFO] WBTC already mapped");
        }
        
        vm.stopBroadcast();
        console.log("  [OK] Rise configured");
    }
    
    function _configureAppchainChainBalanceManager(uint256 privateKey) internal {
        console.log("4. Configuring Appchain ChainBalanceManager...");
        
        vm.createSelectFork("https://appchain.caff.testnet.espresso.network");
        vm.startBroadcast(privateKey);
        
        ChainBalanceManager chainBalanceManager = ChainBalanceManager(APPCHAIN_CHAIN_BALANCE_MANAGER);
        
        // Set destination configuration
        chainBalanceManager.setDestinationConfig(RARI_DOMAIN, RARI_BALANCE_MANAGER);
        console.log("  [OK] Set destination to Rari");
        
        // Add token mappings
        try chainBalanceManager.addToken(APPCHAIN_USDT, RARI_GS_USDT) {
            console.log("  [OK] Added USDT -> gsUSDT mapping");
        } catch {
            console.log("  [INFO] USDT already mapped");
        }
        
        try chainBalanceManager.addToken(APPCHAIN_WETH, RARI_GS_WETH) {
            console.log("  [OK] Added WETH -> gsWETH mapping");
        } catch {
            console.log("  [INFO] WETH already mapped");
        }
        
        try chainBalanceManager.addToken(APPCHAIN_WBTC, RARI_GS_WBTC) {
            console.log("  [OK] Added WBTC -> gsWBTC mapping");
        } catch {
            console.log("  [INFO] WBTC already mapped");
        }
        
        vm.stopBroadcast();
        console.log("  [OK] Appchain configured");
    }
}