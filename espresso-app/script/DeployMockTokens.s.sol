// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/mock/MockERC20.sol";

contract DeployMockTokensScript is Script {
    struct TokenConfig {
        string name;
        string symbol;
        uint8 decimals;
    }
    
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        vm.startBroadcast(deployerPrivateKey);
        
        // Deploy WBTC (8 decimals)
        MockERC20 wbtc = new MockERC20("Wrapped Bitcoin", "WBTC", 8);
        console.log("WBTC deployed at:", address(wbtc));
        
        // Deploy WETH (18 decimals)
        MockERC20 weth = new MockERC20("Wrapped Ether", "WETH", 18);
        console.log("WETH deployed at:", address(weth));
        
        // Deploy USDT (6 decimals)
        MockERC20 usdt = new MockERC20("Tether USD", "USDT", 6);
        console.log("USDT deployed at:", address(usdt));
        
        vm.stopBroadcast();
        
        // Log deployment info
        console.log("\n=== Mock Token Deployment Complete ===");
        console.log("Network:", block.chainid);
        console.log("WBTC:", address(wbtc), "(8 decimals)");
        console.log("WETH:", address(weth), "(18 decimals)");
        console.log("USDT:", address(usdt), "(6 decimals)");
        console.log("========================================");
    }
    
    function deploySpecificToken(string memory symbol) external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        vm.startBroadcast(deployerPrivateKey);
        
        address tokenAddress;
        
        if (keccak256(bytes(symbol)) == keccak256(bytes("WBTC"))) {
            MockERC20 token = new MockERC20("Wrapped Bitcoin", "WBTC", 8);
            tokenAddress = address(token);
        } else if (keccak256(bytes(symbol)) == keccak256(bytes("WETH"))) {
            MockERC20 token = new MockERC20("Wrapped Ether", "WETH", 18);
            tokenAddress = address(token);
        } else if (keccak256(bytes(symbol)) == keccak256(bytes("USDT"))) {
            MockERC20 token = new MockERC20("Tether USD", "USDT", 6);
            tokenAddress = address(token);
        } else {
            revert("Unsupported token symbol");
        }
        
        console.log(string(abi.encodePacked(symbol, " deployed at:")), tokenAddress);
        
        vm.stopBroadcast();
    }
}