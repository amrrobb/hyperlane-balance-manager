// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {ChainBalanceManager} from "../../src/ChainBalanceManager.sol";
import {MockERC20} from "../../src/mock/MockERC20.sol";

/**
 * @title Verify Withdraw Status
 * @dev Checks unlocked token balance on source chain after cross-chain withdrawal
 * 
 * Usage: 
 * - Arbitrum: forge script script/cross-chain/VerifyWithdraw.s.sol --rpc-url $ARBITRUM_SEPOLIA_RPC
 * - Rise: forge script script/cross-chain/VerifyWithdraw.s.sol --rpc-url $RISE_SEPOLIA_RPC  
 * - Appchain: forge script script/cross-chain/VerifyWithdraw.s.sol --rpc-url $APPCHAIN_TESTNET_RPC
 */
contract VerifyWithdrawScript is Script {
    
    function getChainBalanceManager(uint256 chainId) internal pure returns (address) {
        if (chainId == 421614) return 0x3045d3F470DC234909fe385c6432C33B1Bf83142; // Arbitrum
        if (chainId == 11155931) return 0xdd7bFBE108A6D22a0f809391291462EafCd9DC98; // Rise
        if (chainId == 4661) return 0xDD239eD29C963B4acf8092bf43842208F9c2A51a; // Appchain
        return address(0);
    }
    
    function getUSDTToken(uint256 chainId) internal pure returns (address) {
        if (chainId == 421614) return 0x5eafC52D170ff391D41FBA99A7e91b9c4D49929a; // Arbitrum
        if (chainId == 11155931) return 0x7A82c3054ACD15135BD41e054f0A45124Ef75b79; // Rise  
        if (chainId == 4661) return 0x1362Dd75d8F1579a0Ebd62DF92d8F3852C3a7516; // Appchain
        return address(0);
    }
    
    function getWETHToken(uint256 chainId) internal pure returns (address) {
        if (chainId == 421614) return 0x6B4C6C7521B3Ed61a9fA02E926b73D278B2a6ca7; // Arbitrum
        if (chainId == 11155931) return 0x069387692E78638FaB64a485907eB8923e49685D; // Rise
        if (chainId == 4661) return 0x02950119C4CCD1993f7938A55B8Ab8384C3CcE4F; // Appchain
        return address(0);
    }
    
    function getWBTCToken(uint256 chainId) internal pure returns (address) {
        if (chainId == 421614) return 0x24E55f604FF98a03B9493B53bA3ddEbD7d02733A; // Arbitrum
        if (chainId == 11155931) return 0x78910F83C294a6056ACe2066F33136Fb97aC0f43; // Rise
        if (chainId == 4661) return 0xb2e9Eabb827b78e2aC66bE17327603778D117d18; // Appchain
        return address(0);
    }
    
    function getChainName(uint256 chainId) internal pure returns (string memory) {
        if (chainId == 421614) return "Arbitrum Sepolia";
        if (chainId == 11155931) return "Rise Sepolia";
        if (chainId == 4661) return "Appchain Testnet";
        return "Unknown Chain";
    }
    
    function run() external view {
        address user;
        try vm.envAddress("USER_ADDRESS") returns (address userAddr) {
            user = userAddr;
        } catch {
            // Fallback to deployer address
            uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
            user = vm.addr(deployerPrivateKey);
        }
        
        uint256 currentChainId = block.chainid;
        
        console.log("=== GTX Withdrawal Verification ===");
        console.log("User Address:", user);
        console.log("Current Chain: %s (ID: %s)", getChainName(currentChainId), currentChainId);
        console.log("");
        
        address chainBalanceManager = getChainBalanceManager(currentChainId);
        if (chainBalanceManager == address(0)) {
            console.log("[ERROR] Chain not supported or ChainBalanceManager not deployed");
            console.log("Supported chains:");
            console.log("- Arbitrum Sepolia (421614)");
            console.log("- Rise Sepolia (11155931)");
            console.log("- Appchain Testnet (4661)");
            return;
        }
        
        ChainBalanceManager manager = ChainBalanceManager(chainBalanceManager);
        console.log("ChainBalanceManager: %s", chainBalanceManager);
        console.log("");
        
        // Check unlocked balances for all tokens
        _checkUnlockedBalance(manager, user, getUSDTToken(currentChainId), "USDT");
        _checkUnlockedBalance(manager, user, getWETHToken(currentChainId), "WETH");
        _checkUnlockedBalance(manager, user, getWBTCToken(currentChainId), "WBTC");
        
        console.log("=== Withdrawal Instructions ===");
        console.log("If you have unlocked tokens, withdraw them using:");
        console.log("cast send %s \"withdraw(address,uint256)\" [TOKEN_ADDRESS] [AMOUNT] \\", chainBalanceManager);
        console.log("  --rpc-url [RPC_URL] --private-key $PRIVATE_KEY");
        console.log("");
        console.log("Example for USDT:");
        console.log("cast send %s \"withdraw(address,uint256)\" %s [AMOUNT] \\", chainBalanceManager, getUSDTToken(currentChainId));
        console.log("  --rpc-url [RPC_URL] --private-key $PRIVATE_KEY");
    }
    
    function _checkUnlockedBalance(
        ChainBalanceManager manager,
        address user,
        address token,
        string memory tokenName
    ) internal view {
        try manager.unlockedBalanceOf(user, token) returns (uint256 unlockedBalance) {
            try manager.balanceOf(user, token) returns (uint256 depositedBalance) {
                MockERC20 tokenContract = MockERC20(token);
                uint256 walletBalance = tokenContract.balanceOf(user);
                uint256 decimals = tokenContract.decimals();
                
                console.log("%s:", tokenName);
                console.log("  Contract: %s", token);
                console.log("  Decimals: %s", decimals);
                console.log("  Wallet Balance: %s", walletBalance);
                console.log("  Deposited Balance: %s", depositedBalance);
                console.log("  Unlocked Balance: %s", unlockedBalance);
                
                if (unlockedBalance > 0) {
                    console.log("  [OK] Ready to withdraw: %s", unlockedBalance);
                } else {
                    console.log("  [WARNING] No unlocked tokens - withdrawal may still be processing");
                }
                console.log("");
            } catch {
                console.log("%s: Error reading deposited balance", tokenName);
                console.log("");
            }
        } catch {
            console.log("%s: Error reading unlocked balance", tokenName);
            console.log("");
        }
    }
}