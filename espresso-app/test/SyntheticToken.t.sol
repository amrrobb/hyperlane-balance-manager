// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {SyntheticToken} from "../src/SyntheticToken.sol";
import {TokenRegistry} from "../src/TokenRegistry.sol";
import {HelperTestnet} from "../src/HelperTestnet.sol";

contract SyntheticTokenTest is Test {
    SyntheticToken public gsUSDT;
    SyntheticToken public gsWETH;
    TokenRegistry public registry;
    HelperTestnet public helper;
    
    address public owner = address(0x1);
    address public user = address(0x2);
    address public bridge = address(0x3);
    
    uint32 constant ARBITRUM_CHAIN_ID = 421614;
    uint32 constant RARI_CHAIN_ID = 1918988905;
    
    address constant USDT_ARBITRUM = address(0x100);
    address constant WETH_ARBITRUM = address(0x101);

    function setUp() public {
        vm.startPrank(owner);
        
        // Deploy helper and registry
        helper = new HelperTestnet();
        registry = new TokenRegistry(owner, address(helper));
        
        // Deploy synthetic tokens
        gsUSDT = new SyntheticToken("GTX Synthetic USDT", "gsUSDT", 6, address(registry));
        gsWETH = new SyntheticToken("GTX Synthetic WETH", "gsWETH", 18, address(registry));
        
        // Register tokens in registry
        registry.registerSyntheticToken(address(gsUSDT));
        registry.registerSyntheticToken(address(gsWETH));
        
        // Add token mappings for testing
        registry.addTokenMapping(
            address(gsUSDT),
            ARBITRUM_CHAIN_ID,
            USDT_ARBITRUM,
            6,  // source decimals
            6,  // synthetic decimals
            "USDT"
        );
        
        registry.addTokenMapping(
            address(gsWETH),
            ARBITRUM_CHAIN_ID,
            WETH_ARBITRUM,
            18, // source decimals
            18, // synthetic decimals
            "WETH"
        );
        
        vm.stopPrank();
    }

    function testTokenBasics() public {
        assertEq(gsUSDT.name(), "GTX Synthetic USDT");
        assertEq(gsUSDT.symbol(), "gsUSDT");
        assertEq(gsUSDT.decimals(), 6);
        assertEq(gsUSDT.totalSupply(), 0);
        
        assertEq(gsWETH.name(), "GTX Synthetic WETH");
        assertEq(gsWETH.symbol(), "gsWETH");
        assertEq(gsWETH.decimals(), 18);
        assertEq(gsWETH.totalSupply(), 0);
    }

    function testRegistryReference() public {
        assertEq(address(gsUSDT.tokenRegistry()), address(registry));
        assertEq(address(gsWETH.tokenRegistry()), address(registry));
    }

    function testMint() public {
        uint256 mintAmount = 1000 * 10**6; // 1000 USDT
        
        vm.expectEmit(true, true, true, true);
        emit SyntheticToken.Minted(user, mintAmount, ARBITRUM_CHAIN_ID);
        
        vm.prank(owner);
        gsUSDT.mint(user, mintAmount, ARBITRUM_CHAIN_ID);
        
        assertEq(gsUSDT.balanceOf(user), mintAmount);
        assertEq(gsUSDT.totalSupply(), mintAmount);
    }

    function testBurn() public {
        uint256 mintAmount = 1000 * 10**6; // 1000 USDT
        
        // First mint tokens
        vm.prank(owner);
        gsUSDT.mint(user, mintAmount, ARBITRUM_CHAIN_ID);
        
        uint256 burnAmount = 500 * 10**6; // 500 USDT
        
        vm.expectEmit(true, true, true, true);
        emit SyntheticToken.Burned(user, burnAmount, ARBITRUM_CHAIN_ID);
        
        vm.prank(owner);
        uint256 originalAmount = gsUSDT.burn(user, burnAmount, ARBITRUM_CHAIN_ID);
        
        assertEq(gsUSDT.balanceOf(user), mintAmount - burnAmount);
        assertEq(gsUSDT.totalSupply(), mintAmount - burnAmount);
        assertEq(originalAmount, burnAmount); // Same decimals, so 1:1
    }

    function testBurnWithDecimalConversion() public {
        vm.startPrank(owner);
        
        // Add mapping with different decimals
        registry.addTokenMapping(
            address(gsUSDT),
            RARI_CHAIN_ID,
            WETH_ARBITRUM,
            18, // source: WETH 18 decimals
            6,  // synthetic: gsUSDT 6 decimals
            "WETH"
        );
        
        uint256 mintAmount = 1 * 10**6; // 1 gsUSDT (6 decimals)
        gsUSDT.mint(user, mintAmount, RARI_CHAIN_ID);
        
        uint256 originalAmount = gsUSDT.burn(user, mintAmount, RARI_CHAIN_ID);
        
        // Should convert back to 18 decimals
        assertEq(originalAmount, 1 * 10**18); // 1 WETH (18 decimals)
        
        vm.stopPrank();
    }

    function testConvertToSynthetic() public {
        vm.startPrank(owner);
        
        // Add mapping with different decimals
        registry.addTokenMapping(
            address(gsUSDT),
            RARI_CHAIN_ID,
            WETH_ARBITRUM,
            18, // source: WETH 18 decimals
            6,  // synthetic: gsUSDT 6 decimals
            "WETH"
        );
        
        uint256 sourceAmount = 1 * 10**18; // 1 WETH
        uint256 syntheticAmount = gsUSDT.convertToSynthetic(sourceAmount, RARI_CHAIN_ID);
        
        assertEq(syntheticAmount, 1 * 10**6); // 1 gsUSDT (truncated to 6 decimals)
        
        vm.stopPrank();
    }

    function testConvertFromSynthetic() public {
        vm.startPrank(owner);
        
        // Add mapping with different decimals
        registry.addTokenMapping(
            address(gsUSDT),
            RARI_CHAIN_ID,
            WETH_ARBITRUM,
            18, // source: WETH 18 decimals
            6,  // synthetic: gsUSDT 6 decimals
            "WETH"
        );
        
        uint256 syntheticAmount = 1 * 10**6; // 1 gsUSDT
        uint256 sourceAmount = gsUSDT.convertFromSynthetic(syntheticAmount, RARI_CHAIN_ID);
        
        assertEq(sourceAmount, 1 * 10**18); // 1 WETH (restored to 18 decimals)
        
        vm.stopPrank();
    }

    function testGetSupportedChains() public {
        uint32[] memory supportedChains = gsUSDT.getSupportedChains();
        assertEq(supportedChains.length, 1);
        assertEq(supportedChains[0], ARBITRUM_CHAIN_ID);
    }

    function testIsChainSupported() public {
        assertTrue(gsUSDT.isChainSupported(ARBITRUM_CHAIN_ID));
        assertFalse(gsUSDT.isChainSupported(999999)); // Non-existent chain
    }

    function testGetSourceToken() public {
        TokenRegistry.TokenMapping memory tokenMapping = gsUSDT.getSourceToken(ARBITRUM_CHAIN_ID);
        
        assertEq(tokenMapping.sourceToken, USDT_ARBITRUM);
        assertEq(tokenMapping.sourceDecimals, 6);
        assertEq(tokenMapping.syntheticDecimals, 6);
        assertTrue(tokenMapping.isActive);
        assertEq(tokenMapping.sourceSymbol, "USDT");
    }

    // Error testing
    function testRevert_OnlyRegistryOwner_Mint() public {
        vm.expectRevert(abi.encodeWithSelector(SyntheticToken.OnlyRegistryOwner.selector));
        vm.prank(user);
        gsUSDT.mint(user, 1000 * 10**6, ARBITRUM_CHAIN_ID);
    }

    function testRevert_OnlyRegistryOwner_Burn() public {
        // First mint tokens as owner
        vm.prank(owner);
        gsUSDT.mint(user, 1000 * 10**6, ARBITRUM_CHAIN_ID);
        
        // Try to burn as non-owner
        vm.expectRevert(abi.encodeWithSelector(SyntheticToken.OnlyRegistryOwner.selector));
        vm.prank(user);
        gsUSDT.burn(user, 500 * 10**6, ARBITRUM_CHAIN_ID);
    }

    function testRevert_InsufficientBalance_Burn() public {
        // Try to burn tokens without having any
        vm.expectRevert();
        vm.prank(owner);
        gsUSDT.burn(user, 1000 * 10**6, ARBITRUM_CHAIN_ID);
    }

    function testRevert_BurnMoreThanBalance() public {
        uint256 mintAmount = 1000 * 10**6;
        uint256 burnAmount = 1500 * 10**6; // More than minted
        
        vm.prank(owner);
        gsUSDT.mint(user, mintAmount, ARBITRUM_CHAIN_ID);
        
        vm.expectRevert();
        vm.prank(owner);
        gsUSDT.burn(user, burnAmount, ARBITRUM_CHAIN_ID);
    }

    function testStandardERC20Functions() public {
        uint256 mintAmount = 1000 * 10**6;
        
        vm.prank(owner);
        gsUSDT.mint(user, mintAmount, ARBITRUM_CHAIN_ID);
        
        // Test approval
        vm.prank(user);
        gsUSDT.approve(bridge, 500 * 10**6);
        assertEq(gsUSDT.allowance(user, bridge), 500 * 10**6);
        
        // Test transfer
        vm.prank(user);
        gsUSDT.transfer(bridge, 200 * 10**6);
        assertEq(gsUSDT.balanceOf(user), 800 * 10**6);
        assertEq(gsUSDT.balanceOf(bridge), 200 * 10**6);
        
        // Test transferFrom
        vm.prank(bridge);
        gsUSDT.transferFrom(user, bridge, 300 * 10**6);
        assertEq(gsUSDT.balanceOf(user), 500 * 10**6);
        assertEq(gsUSDT.balanceOf(bridge), 500 * 10**6);
        assertEq(gsUSDT.allowance(user, bridge), 200 * 10**6);
    }
}