// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {TokenRegistry} from "../src/TokenRegistry.sol";
import {HelperTestnet} from "../src/HelperTestnet.sol";
import {SyntheticToken} from "../src/SyntheticToken.sol";

contract TokenRegistryTest is Test {
    TokenRegistry public registry;
    HelperTestnet public helper;
    SyntheticToken public gsUSDT;
    SyntheticToken public gsWETH;
    
    address public owner = address(0x1);
    address public user = address(0x2);
    
    // Mock chain IDs and addresses
    uint32 constant ARBITRUM_CHAIN_ID = 421614;
    uint32 constant RARI_CHAIN_ID = 1918988905;
    
    address constant USDT_ARBITRUM = address(0x100);
    address constant WETH_ARBITRUM = address(0x101);

    function setUp() public {
        vm.startPrank(owner);
        
        // Deploy helper with chain configurations
        helper = new HelperTestnet();
        
        // Deploy token registry
        registry = new TokenRegistry(owner, address(helper));
        
        // Deploy synthetic tokens with specific decimals
        gsUSDT = new SyntheticToken("GTX Synthetic USDT", "gsUSDT", 6, address(registry));
        gsWETH = new SyntheticToken("GTX Synthetic WETH", "gsWETH", 18, address(registry));
        
        vm.stopPrank();
    }

    function testRegistrySyntheticToken() public {
        vm.prank(owner);
        registry.registerSyntheticToken(address(gsUSDT));
        
        assertTrue(registry.isRegisteredToken(address(gsUSDT)));
        
        address[] memory tokens = registry.getRegisteredTokens();
        assertEq(tokens.length, 1);
        assertEq(tokens[0], address(gsUSDT));
    }

    function testAddTokenMapping() public {
        vm.startPrank(owner);
        
        // Register synthetic token first
        registry.registerSyntheticToken(address(gsUSDT));
        
        // Add token mapping: USDT (6 decimals) → gsUSDT (6 decimals)
        registry.addTokenMapping(
            address(gsUSDT),
            ARBITRUM_CHAIN_ID,
            USDT_ARBITRUM,
            6,  // source decimals
            6,  // synthetic decimals
            "USDT"
        );
        
        // Verify mapping exists
        assertTrue(registry.isMappingActive(address(gsUSDT), ARBITRUM_CHAIN_ID));
        
        // Get mapping details
        TokenRegistry.TokenMapping memory tokenMapping = registry.getTokenMapping(
            address(gsUSDT), 
            ARBITRUM_CHAIN_ID
        );
        
        assertEq(tokenMapping.sourceToken, USDT_ARBITRUM);
        assertEq(tokenMapping.sourceDecimals, 6);
        assertEq(tokenMapping.syntheticDecimals, 6);
        assertTrue(tokenMapping.isActive);
        assertEq(tokenMapping.sourceSymbol, "USDT");
        
        vm.stopPrank();
    }

    function testDecimalConversion_SameDecimals() public {
        vm.startPrank(owner);
        
        registry.registerSyntheticToken(address(gsUSDT));
        registry.addTokenMapping(
            address(gsUSDT),
            ARBITRUM_CHAIN_ID, 
            USDT_ARBITRUM,
            6,  // source: 6 decimals
            6,  // synthetic: 6 decimals
            "USDT"
        );
        
        // Test conversion: 1000 USDT (6 decimals) → 1000 gsUSDT (6 decimals)
        uint256 sourceAmount = 1000 * 10**6;  // 1000 USDT
        uint256 syntheticAmount = registry.convertToSyntheticAmount(
            address(gsUSDT),
            ARBITRUM_CHAIN_ID,
            sourceAmount
        );
        
        assertEq(syntheticAmount, 1000 * 10**6);  // Should be 1:1
        
        // Test reverse conversion
        uint256 backToSource = registry.convertToSourceAmount(
            address(gsUSDT),
            ARBITRUM_CHAIN_ID,
            syntheticAmount
        );
        
        assertEq(backToSource, sourceAmount);  // Should be exact
        
        vm.stopPrank();
    }

    function testDecimalConversion_SourceHigher() public {
        vm.startPrank(owner);
        
        registry.registerSyntheticToken(address(gsUSDT));
        registry.addTokenMapping(
            address(gsUSDT),
            ARBITRUM_CHAIN_ID,
            WETH_ARBITRUM,
            18, // source: 18 decimals (WETH)
            6,  // synthetic: 6 decimals (gsUSDT standardized)
            "WETH"
        );
        
        // Test conversion: 1 WETH (18 decimals) → gsUSDT (6 decimals)
        uint256 sourceAmount = 1 * 10**18;  // 1 WETH
        uint256 syntheticAmount = registry.convertToSyntheticAmount(
            address(gsUSDT),
            ARBITRUM_CHAIN_ID,
            sourceAmount
        );
        
        uint256 expectedSynthetic = 1 * 10**6;  // Truncated to 6 decimals
        assertEq(syntheticAmount, expectedSynthetic);
        
        // Test reverse conversion
        uint256 backToSource = registry.convertToSourceAmount(
            address(gsUSDT),
            ARBITRUM_CHAIN_ID, 
            syntheticAmount
        );
        
        assertEq(backToSource, sourceAmount);  // Should restore original
        
        vm.stopPrank();
    }

    function testDecimalConversion_SyntheticHigher() public {
        vm.startPrank(owner);
        
        registry.registerSyntheticToken(address(gsWETH));
        registry.addTokenMapping(
            address(gsWETH),
            ARBITRUM_CHAIN_ID,
            USDT_ARBITRUM,
            6,  // source: 6 decimals (USDT)
            18, // synthetic: 18 decimals (gsWETH) 
            "USDT"
        );
        
        // Test conversion: 1000 USDT (6 decimals) → gsWETH (18 decimals)
        uint256 sourceAmount = 1000 * 10**6;  // 1000 USDT
        uint256 syntheticAmount = registry.convertToSyntheticAmount(
            address(gsWETH),
            ARBITRUM_CHAIN_ID,
            sourceAmount
        );
        
        uint256 expectedSynthetic = 1000 * 10**18;  // Padded to 18 decimals
        assertEq(syntheticAmount, expectedSynthetic);
        
        // Test reverse conversion
        uint256 backToSource = registry.convertToSourceAmount(
            address(gsWETH),
            ARBITRUM_CHAIN_ID,
            syntheticAmount
        );
        
        assertEq(backToSource, sourceAmount);  // Should restore original
        
        vm.stopPrank();
    }

    function testGetConversionRate() public {
        vm.startPrank(owner);
        
        registry.registerSyntheticToken(address(gsUSDT));
        registry.addTokenMapping(
            address(gsUSDT),
            ARBITRUM_CHAIN_ID,
            WETH_ARBITRUM,
            18, // source: WETH 18 decimals
            6,  // synthetic: gsUSDT 6 decimals
            "WETH"
        );
        
        (uint256 rate, uint8 sourceDecimals, uint8 syntheticDecimals) = 
            registry.getConversionRate(address(gsUSDT), ARBITRUM_CHAIN_ID);
            
        assertEq(rate, 10**12);  // 10^(18-6)
        assertEq(sourceDecimals, 18);
        assertEq(syntheticDecimals, 6);
        
        vm.stopPrank();
    }

    function testReverseMapping() public {
        vm.startPrank(owner);
        
        registry.registerSyntheticToken(address(gsUSDT));
        registry.addTokenMapping(
            address(gsUSDT),
            ARBITRUM_CHAIN_ID,
            USDT_ARBITRUM,
            6, 6, "USDT"
        );
        
        // Test reverse lookup
        address syntheticToken = registry.getSyntheticToken(ARBITRUM_CHAIN_ID, USDT_ARBITRUM);
        assertEq(syntheticToken, address(gsUSDT));
        
        vm.stopPrank();
    }

    function testSupportedChains() public {
        vm.startPrank(owner);
        
        registry.registerSyntheticToken(address(gsUSDT));
        registry.addTokenMapping(address(gsUSDT), ARBITRUM_CHAIN_ID, USDT_ARBITRUM, 6, 6, "USDT");
        registry.addTokenMapping(address(gsUSDT), RARI_CHAIN_ID, USDT_ARBITRUM, 6, 6, "USDT");
        
        uint32[] memory supportedChains = registry.getSupportedChains(address(gsUSDT));
        assertEq(supportedChains.length, 2);
        
        vm.stopPrank();
    }

    function testToggleMapping() public {
        vm.startPrank(owner);
        
        registry.registerSyntheticToken(address(gsUSDT));
        registry.addTokenMapping(address(gsUSDT), ARBITRUM_CHAIN_ID, USDT_ARBITRUM, 6, 6, "USDT");
        
        assertTrue(registry.isMappingActive(address(gsUSDT), ARBITRUM_CHAIN_ID));
        
        registry.toggleTokenMapping(address(gsUSDT), ARBITRUM_CHAIN_ID);
        
        assertFalse(registry.isMappingActive(address(gsUSDT), ARBITRUM_CHAIN_ID));
        
        vm.stopPrank();
    }

    // Error testing
    function testRevert_UnregisteredToken() public {
        vm.startPrank(owner);
        
        vm.expectRevert(abi.encodeWithSelector(TokenRegistry.InvalidSyntheticToken.selector, address(gsUSDT)));
        registry.addTokenMapping(address(gsUSDT), ARBITRUM_CHAIN_ID, USDT_ARBITRUM, 6, 6, "USDT");
        
        vm.stopPrank();
    }

    function testRevert_MappingNotExists() public {
        vm.startPrank(owner);
        
        vm.expectRevert(abi.encodeWithSelector(
            TokenRegistry.TokenMappingNotExists.selector, 
            address(gsUSDT), 
            ARBITRUM_CHAIN_ID
        ));
        registry.getTokenMapping(address(gsUSDT), ARBITRUM_CHAIN_ID);
        
        vm.stopPrank();
    }

    function testRevert_OnlyOwner() public {
        vm.expectRevert();
        vm.prank(user);
        registry.registerSyntheticToken(address(gsUSDT));
    }
}