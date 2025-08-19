// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {BalanceManager} from "../../src/BalanceManager.sol";
import {TokenRegistry} from "../../src/TokenRegistry.sol";
import {SyntheticToken} from "../../src/SyntheticToken.sol";

/**
 * @title Setup Token Registry
 * @dev Complete setup script for TokenRegistry and BalanceManager token configuration
 * This script registers synthetic tokens in TokenRegistry and adds them to BalanceManager
 * 
 * Usage: forge script script/setup/SetupTokenRegistry.s.sol:SetupTokenRegistry --broadcast
 */
contract SetupTokenRegistry is Script {
    // Contract addresses from deployed-contracts.ts
    address constant RARI_BALANCE_MANAGER = 0xDf997311A013F15Df5264172f3a448B14917CFE8;
    address constant RARI_TOKEN_REGISTRY = 0x13013075DFc0793f2C6E258d9a3c40881E6DA43F;
    
    // Synthetic tokens (NEW addresses)
    address constant RARI_GS_USDT = 0x8bA339dDCC0c7140dC6C2E268ee37bB308cd4C68;
    address constant RARI_GS_WETH = 0xC7A1777e80982E01e07406e6C6E8B30F5968F836;
    address constant RARI_GS_WBTC = 0x996BB75Aa83EAF0Ee2916F3fb372D16520A99eEF;
    
    // Chain domains for token mappings
    uint32 constant ARBITRUM_DOMAIN = 421614;
    uint32 constant RISE_DOMAIN = 11155931;
    uint32 constant APPCHAIN_DOMAIN = 4661;
    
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
        
        console.log("=== Complete Token Registry & BalanceManager Setup ===");
        console.log("This script registers tokens and sets up mappings");
        console.log("");
        
        vm.createSelectFork("https://rari.caff.testnet.espresso.network");
        vm.startBroadcast(deployerPrivateKey);
        
        TokenRegistry tokenRegistry = TokenRegistry(RARI_TOKEN_REGISTRY);
        BalanceManager balanceManager = BalanceManager(RARI_BALANCE_MANAGER);
        
        // Step 1: Register all synthetic tokens in TokenRegistry
        _registerSyntheticTokens(tokenRegistry);
        
        // Step 2: Add token mappings for all source chains
        _addTokenMappings(tokenRegistry);
        
        // Step 3: Add synthetic tokens to BalanceManager
        _addTokensToBalanceManager(balanceManager);
        
        vm.stopBroadcast();
        
        console.log("");
        console.log("[SUCCESS] Token Registry and BalanceManager configured!");
        console.log("All synthetic tokens registered and ready for cross-chain use!");
    }
    
    function _registerSyntheticTokens(TokenRegistry tokenRegistry) internal {
        console.log("1. Registering synthetic tokens in TokenRegistry...");
        
        // Register gsUSDT
        try tokenRegistry.registerSyntheticToken(RARI_GS_USDT) {
            console.log("  [OK] Registered gsUSDT");
        } catch {
            console.log("  [INFO] gsUSDT already registered");
        }
        
        // Register gsWETH
        try tokenRegistry.registerSyntheticToken(RARI_GS_WETH) {
            console.log("  [OK] Registered gsWETH");
        } catch {
            console.log("  [INFO] gsWETH already registered");
        }
        
        // Register gsWBTC
        try tokenRegistry.registerSyntheticToken(RARI_GS_WBTC) {
            console.log("  [OK] Registered gsWBTC");
        } catch {
            console.log("  [INFO] gsWBTC already registered");
        }
    }
    
    function _addTokenMappings(TokenRegistry tokenRegistry) internal {
        console.log("2. Adding token mappings for all source chains...");
        
        // Get token decimals
        uint8 usdtDecimals = SyntheticToken(RARI_GS_USDT).decimals();
        uint8 wethDecimals = SyntheticToken(RARI_GS_WETH).decimals();
        uint8 wbtcDecimals = SyntheticToken(RARI_GS_WBTC).decimals();
        
        // Arbitrum mappings
        console.log("  Adding Arbitrum mappings...");
        try tokenRegistry.addTokenMapping(
            RARI_GS_USDT,
            ARBITRUM_DOMAIN,
            ARBITRUM_USDT,
            6, // USDT source decimals
            usdtDecimals, // gsUSDT synthetic decimals
            "USDT"
        ) {
            console.log("    [OK] USDT -> gsUSDT (Arbitrum)");
        } catch {
            console.log("    [INFO] USDT mapping already exists (Arbitrum)");
        }
        
        try tokenRegistry.addTokenMapping(
            RARI_GS_WETH,
            ARBITRUM_DOMAIN,
            ARBITRUM_WETH,
            18, // WETH source decimals
            wethDecimals, // gsWETH synthetic decimals
            "WETH"
        ) {
            console.log("    [OK] WETH -> gsWETH (Arbitrum)");
        } catch {
            console.log("    [INFO] WETH mapping already exists (Arbitrum)");
        }
        
        try tokenRegistry.addTokenMapping(
            RARI_GS_WBTC,
            ARBITRUM_DOMAIN,
            ARBITRUM_WBTC,
            8, // WBTC source decimals
            wbtcDecimals, // gsWBTC synthetic decimals
            "WBTC"
        ) {
            console.log("    [OK] WBTC -> gsWBTC (Arbitrum)");
        } catch {
            console.log("    [INFO] WBTC mapping already exists (Arbitrum)");
        }
        
        // Rise mappings
        console.log("  Adding Rise mappings...");
        try tokenRegistry.addTokenMapping(
            RARI_GS_USDT,
            RISE_DOMAIN,
            RISE_USDT,
            6, // USDT source decimals
            usdtDecimals, // gsUSDT synthetic decimals
            "USDT"
        ) {
            console.log("    [OK] USDT -> gsUSDT (Rise)");
        } catch {
            console.log("    [INFO] USDT mapping already exists (Rise)");
        }
        
        try tokenRegistry.addTokenMapping(
            RARI_GS_WETH,
            RISE_DOMAIN,
            RISE_WETH,
            18, // WETH source decimals
            wethDecimals, // gsWETH synthetic decimals
            "WETH"
        ) {
            console.log("    [OK] WETH -> gsWETH (Rise)");
        } catch {
            console.log("    [INFO] WETH mapping already exists (Rise)");
        }
        
        try tokenRegistry.addTokenMapping(
            RARI_GS_WBTC,
            RISE_DOMAIN,
            RISE_WBTC,
            8, // WBTC source decimals
            wbtcDecimals, // gsWBTC synthetic decimals
            "WBTC"
        ) {
            console.log("    [OK] WBTC -> gsWBTC (Rise)");
        } catch {
            console.log("    [INFO] WBTC mapping already exists (Rise)");
        }
        
        // Appchain mappings
        console.log("  Adding Appchain mappings...");
        try tokenRegistry.addTokenMapping(
            RARI_GS_USDT,
            APPCHAIN_DOMAIN,
            APPCHAIN_USDT,
            6, // USDT source decimals
            usdtDecimals, // gsUSDT synthetic decimals
            "USDT"
        ) {
            console.log("    [OK] USDT -> gsUSDT (Appchain)");
        } catch {
            console.log("    [INFO] USDT mapping already exists (Appchain)");
        }
        
        try tokenRegistry.addTokenMapping(
            RARI_GS_WETH,
            APPCHAIN_DOMAIN,
            APPCHAIN_WETH,
            18, // WETH source decimals
            wethDecimals, // gsWETH synthetic decimals
            "WETH"
        ) {
            console.log("    [OK] WETH -> gsWETH (Appchain)");
        } catch {
            console.log("    [INFO] WETH mapping already exists (Appchain)");
        }
        
        try tokenRegistry.addTokenMapping(
            RARI_GS_WBTC,
            APPCHAIN_DOMAIN,
            APPCHAIN_WBTC,
            8, // WBTC source decimals
            wbtcDecimals, // gsWBTC synthetic decimals
            "WBTC"
        ) {
            console.log("    [OK] WBTC -> gsWBTC (Appchain)");
        } catch {
            console.log("    [INFO] WBTC mapping already exists (Appchain)");
        }
    }
    
    function _addTokensToBalanceManager(BalanceManager balanceManager) internal {
        console.log("3. Adding synthetic tokens to BalanceManager...");
        
        // Add gsUSDT to BalanceManager (requires TokenRegistry registration first)
        try balanceManager.addSyntheticToken(RARI_GS_USDT) {
            console.log("  [OK] Added gsUSDT to BalanceManager");
        } catch {
            console.log("  [INFO] gsUSDT already added to BalanceManager");
        }
        
        // Add gsWETH to BalanceManager
        try balanceManager.addSyntheticToken(RARI_GS_WETH) {
            console.log("  [OK] Added gsWETH to BalanceManager");
        } catch {
            console.log("  [INFO] gsWETH already added to BalanceManager");
        }
        
        // Add gsWBTC to BalanceManager
        try balanceManager.addSyntheticToken(RARI_GS_WBTC) {
            console.log("  [OK] Added gsWBTC to BalanceManager");
        } catch {
            console.log("  [INFO] gsWBTC already added to BalanceManager");
        }
    }
}