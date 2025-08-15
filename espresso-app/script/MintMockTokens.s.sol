// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/mock/MockERC20.sol";

contract MintMockTokensScript is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address recipient = vm.addr(deployerPrivateKey);

        // Get token addresses from environment variables
        address wbtcAddress = vm.envAddress("WBTC_ADDRESS");
        address wethAddress = vm.envAddress("WETH_ADDRESS");
        address usdtAddress = vm.envAddress("USDT_ADDRESS");

        vm.startBroadcast(deployerPrivateKey);

        // Mint WBTC (0.1 BTC = 10,000,000 units with 8 decimals)
        MockERC20(wbtcAddress).mint(recipient, 10_000_000);
        console.log("Minted 0.1 WBTC to:", recipient);

        // Mint WETH (1 ETH = 1e18 units with 18 decimals)
        MockERC20(wethAddress).mint(recipient, 1 ether);
        console.log("Minted 1 WETH to:", recipient);

        // Mint USDT (1000 USDT = 1,000,000,000 units with 6 decimals)
        MockERC20(usdtAddress).mint(recipient, 1000 * 10 ** 6);
        console.log("Minted 1000 USDT to:", recipient);

        vm.stopBroadcast();

        console.log("\n=== Mock Token Minting Complete ===");
        console.log("Recipient:", recipient);
        console.log("WBTC balance:", MockERC20(wbtcAddress).balanceOf(recipient));
        console.log("WETH balance:", MockERC20(wethAddress).balanceOf(recipient));
        console.log("USDT balance:", MockERC20(usdtAddress).balanceOf(recipient));
        console.log("====================================");
    }

    function mintToAddress(
        address to
    ) external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");

        address wbtcAddress = vm.envAddress("WBTC_ADDRESS");
        address wethAddress = vm.envAddress("WETH_ADDRESS");
        address usdtAddress = vm.envAddress("USDT_ADDRESS");

        vm.startBroadcast(deployerPrivateKey);

        MockERC20(wbtcAddress).mint(to, 10_000_000);
        MockERC20(wethAddress).mint(to, 1 ether);
        MockERC20(usdtAddress).mint(to, 1000 * 10 ** 6);

        vm.stopBroadcast();

        console.log("Minted tokens to:", to);
    }

    function faucet() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address recipient = vm.addr(deployerPrivateKey);

        address wbtcAddress = vm.envAddress("WBTC_ADDRESS");
        address wethAddress = vm.envAddress("WETH_ADDRESS");
        address usdtAddress = vm.envAddress("USDT_ADDRESS");

        vm.startBroadcast(deployerPrivateKey);

        MockERC20(wbtcAddress).faucet();
        MockERC20(wethAddress).faucet();
        MockERC20(usdtAddress).faucet();

        vm.stopBroadcast();

        console.log("Used faucet for all tokens for:", recipient);
    }

    function mintSpecificToken(string memory symbol, uint256 amount) external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address recipient = vm.addr(deployerPrivateKey);

        vm.startBroadcast(deployerPrivateKey);

        address tokenAddress;
        if (keccak256(bytes(symbol)) == keccak256(bytes("WBTC"))) {
            tokenAddress = vm.envAddress("WBTC_ADDRESS");
        } else if (keccak256(bytes(symbol)) == keccak256(bytes("WETH"))) {
            tokenAddress = vm.envAddress("WETH_ADDRESS");
        } else if (keccak256(bytes(symbol)) == keccak256(bytes("USDT"))) {
            tokenAddress = vm.envAddress("USDT_ADDRESS");
        } else {
            revert("Unsupported token symbol");
        }

        MockERC20(tokenAddress).mint(recipient, amount);
        console.log(string(abi.encodePacked("Minted ", symbol, " to:")), recipient);
        console.log("Amount:", amount);

        vm.stopBroadcast();
    }
}
