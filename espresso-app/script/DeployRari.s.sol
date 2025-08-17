// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {BalanceManager} from "../src/BalanceManager.sol";
import {TokenRegistry} from "../src/TokenRegistry.sol";
import {SyntheticTokenFactory} from "../src/SyntheticTokenFactory.sol";
import {HelperTestnet} from "../src/HelperTestnet.sol";
import {SyntheticToken} from "../src/SyntheticToken.sol";

/**
 * @title DeployRari
 * @dev Deploys all GTX Host chain contracts on Rari Testnet
 *
 * Usage:
 * forge script script/DeployRari.s.sol:DeployRari --rpc-url $RARI_RPC_URL --broadcast --verify
 */
contract DeployRari is Script {
    // Rari Testnet configuration
    uint256 constant RARI_CHAIN_ID = 1_918_988_905;

    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);

        // Get network configuration BEFORE broadcast (no gas cost)
        HelperTestnet helperTestnet = new HelperTestnet();
        HelperTestnet.ChainInfo memory rariConfig = helperTestnet.getChainInfo(RARI_CHAIN_ID);

        console.log("=== Deploying GTX Host Chain Contracts on Rari Testnet ===");
        console.log("Deployer:", deployer);
        console.log("Chain ID:", RARI_CHAIN_ID);
        console.log("Using mailbox:", rariConfig.mailbox);

        // 1. Deploy HelperTestnet (for TokenRegistry reference)
        console.log("\n1. Deploying HelperTestnet...");
        HelperTestnet deployedHelperTestnet = new HelperTestnet();
        console.log("HelperTestnet deployed at:", address(deployedHelperTestnet));

        vm.startBroadcast(deployerPrivateKey);

        // 2. Deploy TokenRegistry
        console.log("\n2. Deploying TokenRegistry...");
        TokenRegistry tokenRegistry = new TokenRegistry(deployer, address(deployedHelperTestnet));
        console.log("TokenRegistry deployed at:", address(tokenRegistry));

        // 3. Deploy SyntheticTokenFactory
        console.log("\n3. Deploying SyntheticTokenFactory...");
        SyntheticTokenFactory tokenFactory =
            new SyntheticTokenFactory(address(tokenRegistry), deployer);
        console.log("SyntheticTokenFactory deployed at:", address(tokenFactory));

        // 4. Deploy BalanceManager
        console.log("\n4. Deploying BalanceManager...");
        BalanceManager balanceManager =
            new BalanceManager(rariConfig.mailbox, address(tokenRegistry), deployer);
        console.log("BalanceManager deployed at:", address(balanceManager));

        // 5. Deploy synthetic tokens
        console.log("\n5. Deploying synthetic tokens...");

        // gsUSDT - 6 decimals (same as USDT)
        SyntheticToken gsUSDT =
            new SyntheticToken("GTX Synthetic USDT", "gsUSDT", 6, address(tokenFactory));
        console.log("gsUSDT deployed at:", address(gsUSDT));

        // gsWETH - 18 decimals (same as WETH)
        SyntheticToken gsWETH =
            new SyntheticToken("GTX Synthetic WETH", "gsWETH", 18, address(tokenFactory));
        console.log("gsWETH deployed at:", address(gsWETH));

        // gsWBTC - 8 decimals (same as WBTC)
        SyntheticToken gsWBTC =
            new SyntheticToken("GTX Synthetic WBTC", "gsWBTC", 8, address(tokenFactory));
        console.log("gsWBTC deployed at:", address(gsWBTC));

        // 6. Configure TokenRegistry with synthetic tokens
        console.log("\n6. Configuring TokenRegistry...");
        tokenRegistry.registerSyntheticToken(address(gsUSDT));
        tokenRegistry.registerSyntheticToken(address(gsWETH));
        tokenRegistry.registerSyntheticToken(address(gsWBTC));
        console.log("Synthetic tokens registered in TokenRegistry");

        // 7. Configure BalanceManager with token mappings
        console.log("\n7. Configuring BalanceManager...");
        balanceManager.addSyntheticToken(address(gsUSDT));
        balanceManager.addSyntheticToken(address(gsWETH));
        balanceManager.addSyntheticToken(address(gsWBTC));
        console.log("Tokens added to BalanceManager");

        vm.stopBroadcast();

        // 8. Output deployment summary
        console.log("\n=== DEPLOYMENT SUMMARY ===");
        console.log("Network: Rari Testnet");
        console.log("Chain ID:", RARI_CHAIN_ID);
        console.log("");
        console.log("Core Contracts:");
        console.log("  HelperTestnet:", address(helperTestnet));
        console.log("  TokenRegistry:", address(tokenRegistry));
        console.log("  SyntheticTokenFactory:", address(tokenFactory));
        console.log("  BalanceManager:", address(balanceManager));
        console.log("");
        console.log("Synthetic Tokens:");
        console.log("  gsUSDT:", address(gsUSDT));
        console.log("  gsWETH:", address(gsWETH));
        console.log("  gsWBTC:", address(gsWBTC));
        console.log("");
        console.log("=== Copy these addresses to deployed-contracts.ts ===");
        console.log("1918988905: {");
        console.log('  BalanceManager: "%s",', address(balanceManager));
        console.log('  TokenRegistry: "%s",', address(tokenRegistry));
        console.log('  SyntheticTokenFactory: "%s",', address(tokenFactory));
        console.log('  gsUSDT: "%s",', address(gsUSDT));
        console.log('  gsWETH: "%s",', address(gsWETH));
        console.log('  gsWBTC: "%s",', address(gsWBTC));
        console.log('  HelperTestnet: "%s"', address(deployedHelperTestnet));
        console.log("},");
    }
}
