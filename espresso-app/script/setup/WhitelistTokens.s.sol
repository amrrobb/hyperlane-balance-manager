// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {ChainBalanceManager} from "../../src/ChainBalanceManager.sol";
import {BalanceManager} from "../../src/BalanceManager.sol";
import {TokenRegistry} from "../../src/TokenRegistry.sol";

/**
 * @title Whitelist Tokens Setup Script
 * @dev Comprehensive script to whitelist tokens across all contracts
 * 
 * Usage:
 * - Arbitrum: forge script script/setup/WhitelistTokens.s.sol --sig "setupArbitrum()" --rpc-url arbitrum_sepolia --broadcast --private-key $PRIVATE_KEY
 * - Rise: forge script script/setup/WhitelistTokens.s.sol --sig "setupRise()" --rpc-url rise_sepolia --broadcast --private-key $PRIVATE_KEY
 * - Appchain: forge script script/setup/WhitelistTokens.s.sol --sig "setupAppchain()" --rpc-url appchain_testnet --broadcast --private-key $PRIVATE_KEY
 * - Rari: forge script script/setup/WhitelistTokens.s.sol --sig "setupRari()" --rpc-url rari_testnet --broadcast --private-key $PRIVATE_KEY
 */
contract WhitelistTokensScript is Script {
    
    // Contract addresses
    struct ChainConfig {
        address chainBalanceManager;
        address balanceManager;
        address tokenRegistry;
        address usdt;
        address weth;
        address wbtc;
        address gsUSDT;
        address gsWETH;
        address gsWBTC;
        uint32 chainId;
        string chainName;
    }
    
    // Rari (Host Chain)
    ChainConfig rari = ChainConfig({
        chainBalanceManager: address(0), // Not applicable
        balanceManager: 0x6B40180257ff6a4be782db5D847d125d3dbf6967,
        tokenRegistry: 0x74078Bc45E3e208bEB4b74522Ab193dCF071d93f,
        usdt: address(0), // Not applicable (synthetic tokens only)
        weth: address(0),
        wbtc: address(0),
        gsUSDT: 0xdc24D265fd29597d29A2bC6311614B1e06a12687,
        gsWETH: 0xf421eFEf1a7C4ddF4aD13d486DE5442E6249237a,
        gsWBTC: 0xFC2b33A33E4C90Bcd327e51b9e7167672152Dd3f,
        chainId: 1918988905,
        chainName: "Rari Testnet"
    });
    
    // Arbitrum Sepolia
    ChainConfig arbitrum = ChainConfig({
        chainBalanceManager: 0x3045d3F470DC234909fe385c6432C33B1Bf83142,
        balanceManager: address(0), // Not applicable
        tokenRegistry: address(0), // Registry is on Rari only
        usdt: 0x5eafC52D170ff391D41FBA99A7e91b9c4D49929a,
        weth: 0x6B4C6C7521B3Ed61a9fA02E926b73D278B2a6ca7,
        wbtc: 0x24E55f604FF98a03B9493B53bA3ddEbD7d02733A,
        gsUSDT: 0xdc24D265fd29597d29A2bC6311614B1e06a12687,
        gsWETH: 0xf421eFEf1a7C4ddF4aD13d486DE5442E6249237a,
        gsWBTC: 0xFC2b33A33E4C90Bcd327e51b9e7167672152Dd3f,
        chainId: 421614,
        chainName: "Arbitrum Sepolia"
    });
    
    // Rise Sepolia
    ChainConfig rise = ChainConfig({
        chainBalanceManager: 0xdd7bFBE108A6D22a0f809391291462EafCd9DC98,
        balanceManager: address(0),
        tokenRegistry: address(0),
        usdt: 0x7A82c3054ACD15135BD41e054f0A45124Ef75b79,
        weth: 0x069387692E78638FaB64a485907eB8923e49685D,
        wbtc: 0x78910F83C294a6056ACe2066F33136Fb97aC0f43,
        gsUSDT: 0xdc24D265fd29597d29A2bC6311614B1e06a12687,
        gsWETH: 0xf421eFEf1a7C4ddF4aD13d486DE5442E6249237a,
        gsWBTC: 0xFC2b33A33E4C90Bcd327e51b9e7167672152Dd3f,
        chainId: 11155931,
        chainName: "Rise Sepolia"
    });
    
    // Appchain Testnet
    ChainConfig appchain = ChainConfig({
        chainBalanceManager: 0xDD239eD29C963B4acf8092bf43842208F9c2A51a,
        balanceManager: address(0),
        tokenRegistry: address(0),
        usdt: 0x1362Dd75d8F1579a0Ebd62DF92d8F3852C3a7516,
        weth: 0x02950119C4CCD1993f7938A55B8Ab8384C3CcE4F,
        wbtc: 0xb2e9Eabb827b78e2aC66bE17327603778D117d18,
        gsUSDT: 0xdc24D265fd29597d29A2bC6311614B1e06a12687,
        gsWETH: 0xf421eFEf1a7C4ddF4aD13d486DE5442E6249237a,
        gsWBTC: 0xFC2b33A33E4C90Bcd327e51b9e7167672152Dd3f,
        chainId: 4661,
        chainName: "Appchain Testnet"
    });
    
    function setupArbitrum() external {
        _setupSourceChain(arbitrum);
    }
    
    function setupRise() external {
        _setupSourceChain(rise);
    }
    
    function setupAppchain() external {
        _setupSourceChain(appchain);
    }
    
    function setupRari() external {
        _setupHostChain(rari);
    }
    
    function _setupSourceChain(ChainConfig memory config) internal {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);
        
        console.log("=== Setting up %s (Source Chain) ===", config.chainName);
        console.log("Chain ID:", config.chainId);
        console.log("Deployer:", deployer);
        console.log("ChainBalanceManager:", config.chainBalanceManager);
        console.log("");
        
        vm.startBroadcast(deployerPrivateKey);
        
        ChainBalanceManager chainBalanceManager = ChainBalanceManager(config.chainBalanceManager);
        
        // Add USDT token
        console.log("Adding USDT token...");
        console.log("  Source token:", config.usdt);
        console.log("  Synthetic token:", config.gsUSDT);
        chainBalanceManager.addToken(config.usdt, config.gsUSDT);
        
        // Add WETH token
        console.log("Adding WETH token...");
        console.log("  Source token:", config.weth);
        console.log("  Synthetic token:", config.gsWETH);
        chainBalanceManager.addToken(config.weth, config.gsWETH);
        
        // Add WBTC token
        console.log("Adding WBTC token...");
        console.log("  Source token:", config.wbtc);
        console.log("  Synthetic token:", config.gsWBTC);
        chainBalanceManager.addToken(config.wbtc, config.gsWBTC);
        
        vm.stopBroadcast();
        
        console.log("");
        console.log("[SUCCESS] All tokens whitelisted on %s!", config.chainName);
        console.log("Users can now deposit USDT, WETH, and WBTC on this chain.");
    }
    
    function _setupHostChain(ChainConfig memory config) internal {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);
        
        console.log("=== Setting up %s (Host Chain) ===", config.chainName);
        console.log("Chain ID:", config.chainId);
        console.log("Deployer:", deployer);
        console.log("BalanceManager:", config.balanceManager);
        console.log("TokenRegistry:", config.tokenRegistry);
        console.log("");
        
        vm.startBroadcast(deployerPrivateKey);
        
        BalanceManager balanceManager = BalanceManager(config.balanceManager);
        TokenRegistry tokenRegistry = TokenRegistry(config.tokenRegistry);
        
        // 1. Register synthetic tokens in TokenRegistry (if not already registered)
        console.log("1. Registering synthetic tokens in TokenRegistry...");
        
        console.log("  Registering gsUSDT:", config.gsUSDT);
        try tokenRegistry.registerSyntheticToken(config.gsUSDT) {
            console.log("    [SUCCESS] gsUSDT registered");
        } catch {
            console.log("    [INFO] gsUSDT already registered");
        }
        
        console.log("  Registering gsWETH:", config.gsWETH);
        try tokenRegistry.registerSyntheticToken(config.gsWETH) {
            console.log("    [SUCCESS] gsWETH registered");
        } catch {
            console.log("    [INFO] gsWETH already registered");
        }
        
        console.log("  Registering gsWBTC:", config.gsWBTC);
        try tokenRegistry.registerSyntheticToken(config.gsWBTC) {
            console.log("    [SUCCESS] gsWBTC registered");
        } catch {
            console.log("    [INFO] gsWBTC already registered");
        }
        
        // 2. Add token mappings for each source chain
        console.log("");
        console.log("2. Adding token mappings for all source chains...");
        
        _addTokenMappings(tokenRegistry, config, arbitrum, "Arbitrum");
        _addTokenMappings(tokenRegistry, config, rise, "Rise");
        _addTokenMappings(tokenRegistry, config, appchain, "Appchain");
        
        // 3. Add synthetic tokens to BalanceManager
        console.log("");
        console.log("3. Adding synthetic tokens to BalanceManager...");
        
        console.log("  Adding gsUSDT to BalanceManager...");
        try balanceManager.addSyntheticToken(config.gsUSDT) {
            console.log("    [SUCCESS] gsUSDT added");
        } catch {
            console.log("    [INFO] gsUSDT already added");
        }
        
        console.log("  Adding gsWETH to BalanceManager...");
        try balanceManager.addSyntheticToken(config.gsWETH) {
            console.log("    [SUCCESS] gsWETH added");
        } catch {
            console.log("    [INFO] gsWETH already added");
        }
        
        console.log("  Adding gsWBTC to BalanceManager...");
        try balanceManager.addSyntheticToken(config.gsWBTC) {
            console.log("    [SUCCESS] gsWBTC added");
        } catch {
            console.log("    [INFO] gsWBTC already added");
        }
        
        // 4. Add supported chains for withdrawals
        console.log("");
        console.log("4. Adding supported chains for withdrawals...");
        
        console.log("  Adding Arbitrum support...");
        try balanceManager.addSupportedChain(arbitrum.chainId, arbitrum.chainBalanceManager) {
            console.log("    [SUCCESS] Arbitrum added");
        } catch {
            console.log("    [INFO] Arbitrum already supported");
        }
        
        console.log("  Adding Rise support...");
        try balanceManager.addSupportedChain(rise.chainId, rise.chainBalanceManager) {
            console.log("    [SUCCESS] Rise added");
        } catch {
            console.log("    [INFO] Rise already supported");
        }
        
        console.log("  Adding Appchain support...");
        try balanceManager.addSupportedChain(appchain.chainId, appchain.chainBalanceManager) {
            console.log("    [SUCCESS] Appchain added");
        } catch {
            console.log("    [INFO] Appchain already supported");
        }
        
        vm.stopBroadcast();
        
        console.log("");
        console.log("[SUCCESS] Host chain setup completed!");
        console.log("All synthetic tokens are ready for trading on Rari!");
    }
    
    function _addTokenMappings(
        TokenRegistry tokenRegistry,
        ChainConfig memory hostConfig,
        ChainConfig memory sourceConfig,
        string memory chainName
    ) internal {
        console.log("  Adding mappings for %s (Chain ID: %s)...", chainName, sourceConfig.chainId);
        
        // USDT mapping
        try tokenRegistry.addTokenMapping(
            hostConfig.gsUSDT,
            sourceConfig.chainId,
            sourceConfig.usdt,
            6, // USDT decimals
            6, // gsUSDT decimals
            "USDT"
        ) {
            console.log("    [SUCCESS] USDT mapping added");
        } catch {
            console.log("    [INFO] USDT mapping already exists");
        }
        
        // WETH mapping
        try tokenRegistry.addTokenMapping(
            hostConfig.gsWETH,
            sourceConfig.chainId,
            sourceConfig.weth,
            18, // WETH decimals
            18, // gsWETH decimals
            "WETH"
        ) {
            console.log("    [SUCCESS] WETH mapping added");
        } catch {
            console.log("    [INFO] WETH mapping already exists");
        }
        
        // WBTC mapping
        try tokenRegistry.addTokenMapping(
            hostConfig.gsWBTC,
            sourceConfig.chainId,
            sourceConfig.wbtc,
            8, // WBTC decimals
            8, // gsWBTC decimals
            "WBTC"
        ) {
            console.log("    [SUCCESS] WBTC mapping added");
        } catch {
            console.log("    [INFO] WBTC mapping already exists");
        }
    }
}