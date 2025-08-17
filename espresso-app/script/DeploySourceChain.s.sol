// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {ChainBalanceManager} from "../src/ChainBalanceManager.sol";
import {MockERC20} from "../src/mock/MockERC20.sol";
import {HelperTestnet} from "../src/HelperTestnet.sol";

/**
 * @title DeploySourceChain
 * @dev Deploys GTX source chain contracts (ChainBalanceManager + Mock tokens)
 *
 * Supports:
 * - Arbitrum Sepolia (421614)
 * - Rise Sepolia (11155931)
 * - Appchain Testnet (4661)
 *
 * Usage:
 * CHAIN_ID=421614 forge script script/DeploySourceChain.s.sol:DeploySourceChain --rpc-url $ARB_RPC_URL --broadcast
 * CHAIN_ID=11155931 forge script script/DeploySourceChain.s.sol:DeploySourceChain --rpc-url $RISE_RPC_URL --broadcast
 * CHAIN_ID=4661 forge script script/DeploySourceChain.s.sol:DeploySourceChain --rpc-url $APPCHAIN_RPC_URL --broadcast
 */
contract DeploySourceChain is Script {
    function getNetworkName(
        uint256 chainId
    ) internal pure returns (string memory) {
        if (chainId == 421_614) return "Arbitrum Sepolia";
        if (chainId == 11_155_931) return "Rise Sepolia";
        if (chainId == 4661) return "Appchain Testnet";
        revert("Unsupported chain ID");
    }

    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);

        uint256 chainId = block.chainid;
        string memory networkName = getNetworkName(chainId);

        // Get network configuration BEFORE broadcast (no gas cost)
        HelperTestnet helperTestnet = new HelperTestnet();
        HelperTestnet.ChainInfo memory chainConfig = helperTestnet.getChainInfo(chainId);

        console.log("=== Deploying GTX Source Chain Contracts ===");
        console.log("Network:", networkName);
        console.log("Chain ID:", chainId);
        console.log("Deployer:", deployer);
        console.log("Mailbox:", chainConfig.mailbox);
        console.log("Domain ID:", chainConfig.domainId);

        vm.startBroadcast(deployerPrivateKey);

        // 1. Deploy ChainBalanceManager
        console.log("\n1. Deploying ChainBalanceManager...");
        ChainBalanceManager chainBalanceManager = new ChainBalanceManager(
            deployer, // initialOwner
            chainConfig.mailbox, // _mailbox
            uint32(1_918_988_905), // _destinationDomain (Rari chain ID by default)
            address(0) // _destinationReceiver (BalanceManager address - will be updated later)
        );
        console.log("ChainBalanceManager deployed at:", address(chainBalanceManager));

        // 2. Deploy mock tokens
        console.log("\n2. Deploying mock tokens...");

        // USDT - 6 decimals
        MockERC20 usdt = new MockERC20("Tether USD", "USDT", 6);
        console.log("USDT deployed at:", address(usdt));

        // WETH - 18 decimals
        MockERC20 weth = new MockERC20("Wrapped Ether", "WETH", 18);
        console.log("WETH deployed at:", address(weth));

        // WBTC - 8 decimals
        MockERC20 wbtc = new MockERC20("Wrapped Bitcoin", "WBTC", 8);
        console.log("WBTC deployed at:", address(wbtc));

        // 3. Whitelist tokens (without synthetic mappings yet)
        console.log("\n3. Whitelisting source tokens...");
        // Note: We'll configure synthetic token mappings after destination deployment
        // For now, just whitelist the source tokens
        console.log("Source tokens deployed, ready for cross-chain configuration");

        // 4. Mint test tokens to deployer
        console.log("\n4. Minting test tokens...");
        usdt.mint(deployer, 1_000_000 * 10 ** 6); // 1M USDT
        weth.mint(deployer, 100 * 10 ** 18); // 100 WETH
        wbtc.mint(deployer, 10 * 10 ** 8); // 10 WBTC
        console.log("Test tokens minted to deployer");

        vm.stopBroadcast();

        // 5. Output deployment summary
        console.log("\n=== DEPLOYMENT SUMMARY ===");
        console.log("Network:", networkName);
        console.log("Chain ID:", chainId);
        console.log("");
        console.log("Core Contracts:");
        console.log("  ChainBalanceManager:", address(chainBalanceManager));
        console.log("");
        console.log("Mock Tokens:");
        console.log("  USDT:", address(usdt));
        console.log("  WETH:", address(weth));
        console.log("  WBTC:", address(wbtc));
        console.log("");
        console.log("=== Copy these addresses to deployed-contracts.ts ===");
        console.log("%d: {", chainId);
        console.log('  ChainBalanceManager: "%s",', address(chainBalanceManager));
        console.log('  USDT: "%s",', address(usdt));
        console.log('  WETH: "%s",', address(weth));
        console.log('  WBTC: "%s"', address(wbtc));
        console.log("},");
        console.log("");
        console.log("IMPORTANT: After destination chain deployment, update ChainBalanceManager with:");
        console.log("1. Set destination BalanceManager address using setDestinationConfig");
        console.log("2. Update token mappings with synthetic token addresses using addToken");
    }
}
