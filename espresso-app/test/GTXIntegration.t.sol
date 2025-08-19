// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {BalanceManager} from "../src/BalanceManager.sol";
import {ChainBalanceManager} from "../src/ChainBalanceManager.sol";
import {SyntheticToken} from "../src/SyntheticToken.sol";
import {SyntheticTokenFactory} from "../src/SyntheticTokenFactory.sol";
import {TokenRegistry} from "../src/TokenRegistry.sol";
import {HelperTestnet} from "../src/HelperTestnet.sol";
import {MockERC20} from "../src/mock/MockERC20.sol";
import {HyperlaneMessages} from "../src/library/HyperlaneMessages.sol";

/**
 * @title GTX Integration Test
 * @dev Tests the complete GTX cross-chain flow:
 * 1. Lock tokens on source chain
 * 2. Bridge to destination chain (mint synthetic tokens)
 * 3. Trade synthetic tokens with authorized operators
 * 4. Withdraw back to source chain
 */
contract GTXIntegrationTest is Test {
    // Contracts
    BalanceManager public balanceManager;
    ChainBalanceManager public chainBalanceManager;
    TokenRegistry public tokenRegistry;
    SyntheticTokenFactory public tokenFactory;
    HelperTestnet public helperTestnet;
    
    // Tokens
    MockERC20 public usdt;  // Source token
    SyntheticToken public gsUSDT;  // Synthetic token
    
    // Mock Hyperlane setup
    MockMailbox public mailbox;
    
    // Test accounts
    address public user = address(0x1);
    address public operator = address(0x2);  // DEX operator
    address public deployer = address(this);
    
    uint32 constant SOURCE_CHAIN_ID = 421614;  // Arbitrum Sepolia
    uint32 constant DESTINATION_CHAIN_ID = 1918988905;  // Rari Testnet
    
    function setUp() public {
        // Setup mock mailbox
        mailbox = new MockMailbox();
        
        // Deploy helper
        helperTestnet = new HelperTestnet();
        
        // Deploy TokenRegistry
        tokenRegistry = new TokenRegistry(deployer, address(helperTestnet));
        
        // Deploy SyntheticTokenFactory
        tokenFactory = new SyntheticTokenFactory(address(tokenRegistry), deployer);
        
        // Deploy BalanceManager (destination chain)
        balanceManager = new BalanceManager(
            address(mailbox),
            address(tokenRegistry),
            deployer
        );
        
        // Deploy ChainBalanceManager (source chain)
        chainBalanceManager = new ChainBalanceManager(
            deployer,
            address(mailbox),
            DESTINATION_CHAIN_ID,
            address(balanceManager)
        );
        
        // Deploy tokens
        usdt = new MockERC20("Tether USD", "USDT", 6);
        gsUSDT = new SyntheticToken("GTX Synthetic USDT", "gsUSDT", 6, address(tokenFactory));
        
        // Setup token mappings
        tokenRegistry.registerSyntheticToken(address(gsUSDT));
        tokenRegistry.addTokenMapping(
            address(gsUSDT),
            SOURCE_CHAIN_ID,
            address(usdt),
            6, // USDT decimals
            6, // gsUSDT decimals
            "USDT" // source symbol
        );
        balanceManager.addSyntheticToken(address(gsUSDT));
        chainBalanceManager.addToken(address(usdt), address(gsUSDT));
        
        // Register ChainBalanceManager with BalanceManager for cross-chain communication
        balanceManager.addSupportedChain(SOURCE_CHAIN_ID, address(chainBalanceManager));
        
        // Setup authorized operator
        balanceManager.setAuthorizedOperator(operator, true);
        
        // Mint test tokens to user
        usdt.mint(user, 1000 * 10**6);  // 1000 USDT
    }
    
    function testCompleteGTXFlow() public {
        uint256 bridgeAmount = 100 * 10**6;  // 100 USDT
        uint256 tokenId = balanceManager.tokenToId(address(gsUSDT));
        
        // 1. User deposits tokens to ChainBalanceManager
        vm.startPrank(user);
        usdt.approve(address(chainBalanceManager), bridgeAmount);
        chainBalanceManager.deposit(address(usdt), bridgeAmount);
        
        // Check deposit
        assertEq(chainBalanceManager.balanceOf(user, address(usdt)), bridgeAmount);
        
        // 2. User bridges to synthetic tokens
        chainBalanceManager.bridgeToSynthetic(address(usdt), bridgeAmount);
        
        // Simulate cross-chain message processing
        _simulateCrossChainMessage(user, bridgeAmount);
        
        // Check synthetic balance
        assertEq(balanceManager.balanceOf(user, tokenId), bridgeAmount);
        vm.stopPrank();
        
        // 3. Operator can lock tokens for trading
        vm.startPrank(operator);
        balanceManager.lockTokens(user, address(gsUSDT), bridgeAmount);
        
        // Check locked balance
        assertEq(balanceManager.lockedBalanceOf(user, operator, tokenId), bridgeAmount);
        assertEq(balanceManager.balanceOf(user, tokenId), 0);
        
        // 4. Operator unlocks tokens
        balanceManager.unlockTokens(user, address(gsUSDT), bridgeAmount);
        vm.stopPrank();
        
        // Check unlocked
        assertEq(balanceManager.lockedBalanceOf(user, operator, tokenId), 0);
        assertEq(balanceManager.balanceOf(user, tokenId), bridgeAmount);
        
        // 5. User withdraws back to source chain
        vm.startPrank(user);
        balanceManager.requestWithdraw(
            address(gsUSDT),
            bridgeAmount,
            SOURCE_CHAIN_ID,
            user
        );
        vm.stopPrank();
        
        // Simulate cross-chain withdraw message
        _simulateWithdrawMessage(user, bridgeAmount);
        
        // Check final balances
        assertEq(balanceManager.balanceOf(user, tokenId), 0);
        assertEq(chainBalanceManager.unlockedBalanceOf(user, address(usdt)), bridgeAmount);
    }
    
    function testUnauthorizedOperator() public {
        uint256 amount = 50 * 10**6;
        uint256 tokenId = balanceManager.tokenToId(address(gsUSDT));
        
        // Give user some synthetic tokens
        _bridgeToSynthetic(user, amount);
        
        // Try to lock with unauthorized operator
        address unauthorized = address(0x999);
        vm.expectRevert();
        vm.startPrank(unauthorized);
        balanceManager.lockTokens(user, address(gsUSDT), amount);
        vm.stopPrank();
    }
    
    function testNonceIncrement() public {
        uint256 amount = 50 * 10**6;
        
        // Check initial nonce
        uint256 initialNonce = chainBalanceManager.userNonces(user);
        
        // Bridge tokens (this should increment nonce)
        _bridgeToSynthetic(user, amount);
        
        // Check nonce incremented
        assertEq(chainBalanceManager.userNonces(user), initialNonce + 1);
    }
    
    // Helper functions
    function _bridgeToSynthetic(address _user, uint256 _amount) internal {
        // Stop any active prank first
        vm.stopPrank();
        
        vm.startPrank(_user);
        usdt.approve(address(chainBalanceManager), _amount);
        chainBalanceManager.deposit(address(usdt), _amount);
        chainBalanceManager.bridgeToSynthetic(address(usdt), _amount);
        vm.stopPrank();
        
        _simulateCrossChainMessage(_user, _amount);
    }
    
    function _simulateCrossChainMessage(address _user, uint256 _amount) internal {
        // Get the nonce that was used for the bridge operation (current nonce - 1)
        uint256 usedNonce = chainBalanceManager.userNonces(_user) - 1;
        
        // Simulate receiving cross-chain message on BalanceManager
        HyperlaneMessages.DepositMessage memory message = HyperlaneMessages.DepositMessage({
            messageType: 2, // DEPOSIT_MESSAGE
            syntheticToken: address(gsUSDT),
            user: _user,
            amount: _amount,
            sourceChainId: SOURCE_CHAIN_ID,
            nonce: usedNonce
        });
        
        bytes memory messageBody = abi.encode(message);
        
        // Stop any active prank before starting mailbox prank
        vm.stopPrank();
        
        // Call handle function as mailbox
        vm.prank(address(mailbox));
        balanceManager.handle(SOURCE_CHAIN_ID, bytes32(uint256(uint160(address(chainBalanceManager)))), messageBody);
    }
    
    function _simulateWithdrawMessage(address _user, uint256 _amount) internal {
        // Get the nonce that was used for the withdraw operation (current nonce - 1)
        uint256 usedNonce = balanceManager.userNonces(_user) - 1;
        
        // Simulate receiving withdraw message on ChainBalanceManager
        HyperlaneMessages.WithdrawMessage memory message = HyperlaneMessages.WithdrawMessage({
            messageType: 1, // WITHDRAW_MESSAGE
            syntheticToken: address(gsUSDT),
            recipient: _user,
            amount: _amount,
            targetChainId: SOURCE_CHAIN_ID,
            nonce: usedNonce
        });
        
        bytes memory messageBody = abi.encode(message);
        
        // Stop any active prank before starting mailbox prank
        vm.stopPrank();
        
        // Call handle function as mailbox
        vm.prank(address(mailbox));
        chainBalanceManager.handle(DESTINATION_CHAIN_ID, bytes32(uint256(uint160(address(balanceManager)))), messageBody);
    }
}

// Mock Mailbox for testing
contract MockMailbox {
    uint32 public constant localDomain = 421614;
    
    function dispatch(uint32, bytes32, bytes calldata) external pure returns (bytes32) {
        return keccak256("mock_message_id");
    }
}