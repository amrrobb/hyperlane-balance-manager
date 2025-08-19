// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {BalanceManager} from "../../src/BalanceManager.sol";
import {SyntheticToken} from "../../src/SyntheticToken.sol";

/**
 * @title Verify Synthetic Token Balance
 * @dev Checks synthetic token balance on Rari after cross-chain deposit
 * 
 * Usage: forge script script/cross-chain/VerifyBalance.s.sol --rpc-url $RARI_TESTNET_RPC
 */
contract VerifyBalanceScript is Script {
    address constant RARI_BALANCE_MANAGER = 0x6B40180257ff6a4be782db5D847d125d3dbf6967;
    address constant RARI_GS_USDT = 0xdc24D265fd29597d29A2bC6311614B1e06a12687;
    address constant RARI_GS_WETH = 0xf421eFEf1a7C4ddF4aD13d486DE5442E6249237a;
    address constant RARI_GS_WBTC = 0xFC2b33A33E4C90Bcd327e51b9e7167672152Dd3f;
    
    function run() external view {
        address user;
        try vm.envAddress("USER_ADDRESS") returns (address userAddr) {
            user = userAddr;
        } catch {
            // Fallback to deployer address
            uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
            user = vm.addr(deployerPrivateKey);
        }
        
        console.log("=== GTX Synthetic Token Balance Verification ===");
        console.log("User Address:", user);
        console.log("Checking balances on Rari Testnet...");
        console.log("");
        
        BalanceManager balanceManager = BalanceManager(RARI_BALANCE_MANAGER);
        
        // Check gsUSDT balance
        _checkTokenBalance(balanceManager, user, RARI_GS_USDT, "gsUSDT");
        
        // Check gsWETH balance  
        _checkTokenBalance(balanceManager, user, RARI_GS_WETH, "gsWETH");
        
        // Check gsWBTC balance
        _checkTokenBalance(balanceManager, user, RARI_GS_WBTC, "gsWBTC");
        
        console.log("");
        console.log("=== Trading Information ===");
        console.log("These synthetic tokens can be used for:");
        console.log("1. Trading on GTX DEX with authorized operators");
        console.log("2. Cross-chain arbitrage opportunities");
        console.log("3. Unified liquidity across multiple chains");
        console.log("4. Withdrawal back to original source chains");
    }
    
    function _checkTokenBalance(
        BalanceManager balanceManager,
        address user,
        address syntheticToken,
        string memory tokenName
    ) internal view {
        try balanceManager.tokenToId(syntheticToken) returns (uint256 tokenId) {
            if (tokenId > 0) {
                uint256 balance = balanceManager.balanceOf(user, tokenId);
                uint256 decimals = SyntheticToken(syntheticToken).decimals();
                
                console.log("%s (Token ID: %s):", tokenName, tokenId);
                console.log("  Balance: %s (raw)", balance);
                console.log("  Decimals: %s", decimals);
                console.log("  Contract: %s", syntheticToken);
                
                if (balance > 0) {
                    console.log("  [OK] Available for trading!");
                } else {
                    console.log("  [WARNING] No balance - deposit tokens from source chain first");
                }
                console.log("");
            }
        } catch {
            console.log("%s: Not registered or error reading", tokenName);
            console.log("");
        }
    }
}