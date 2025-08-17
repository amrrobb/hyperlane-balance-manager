// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "../lib/openzeppelin-contracts/contracts/access/Ownable.sol";
import "../lib/openzeppelin-contracts/contracts/utils/ReentrancyGuard.sol";
import "../lib/openzeppelin-contracts/contracts/token/ERC20/IERC20.sol";
import "../lib/openzeppelin-contracts/contracts/token/ERC20/utils/SafeERC20.sol";
import {IMailbox} from "../lib/hyperlane-monorepo/solidity/contracts/interfaces/IMailbox.sol";
import {IMessageRecipient} from "../lib/hyperlane-monorepo/solidity/contracts/interfaces/IMessageRecipient.sol";

/**
 * @title ChainBalanceManager
 * @dev Vault contract deployed on source chains (Arbitrum, Rise, Appchain)
 * Manages user deposits and handles cross-chain bridge operations to mint synthetics on Rari
 */
contract ChainBalanceManager is Ownable, ReentrancyGuard, IMessageRecipient {
    using SafeERC20 for IERC20;

    // Custom errors
    error TokenNotWhitelisted(address token);
    error TokenAlreadyWhitelisted(address token);
    error TokenNotFound(address token);
    error ZeroAmount();
    error InsufficientBalance(address user, address token, uint256 requested, uint256 available);
    error InsufficientUnlockedBalance(address user, address token, uint256 requested, uint256 available);
    error OnlyMailbox();
    error InvalidMessage();

    struct DepositNotification {
        uint8 messageType; // 2 = deposit_notification
        address syntheticToken;
        address user;
        uint256 amount;
        uint32 sourceChainId;
        uint256 nonce; // Automatic nonce for replay protection
    }

    struct WithdrawMessage {
        uint8 messageType; // 1 = withdraw_request
        address syntheticToken;
        address recipient;
        uint256 amount;
        uint32 targetChainId;
        uint256 nonce; // Automatic nonce for replay protection
    }

    // Message types
    uint8 constant WITHDRAW_REQUEST = 1;
    uint8 constant DEPOSIT_NOTIFICATION = 2;

    // User balances: user => token => amount
    mapping(address => mapping(address => uint256)) public balanceOf;
    
    // Unlocked balances (ready for withdrawal): user => token => amount
    mapping(address => mapping(address => uint256)) public unlockedBalanceOf;
    
    // Whitelisted tokens
    mapping(address => bool) public whitelistedTokens;
    address[] public tokenList;
    
    // Source token to synthetic token mapping
    mapping(address => address) public sourceToSynthetic;
    
    // Reverse mapping: synthetic token to source token  
    mapping(address => address) public syntheticToSource;
    
    // User nonces for replay protection
    mapping(address => uint256) public userNonces;

    // Hyperlane integration
    IMailbox public immutable mailbox;
    uint32 public immutable localDomain;
    uint32 public destinationDomain; // Target domain for synthetic minting
    address public destinationReceiver; // BalanceManager on destination chain

    // Processed messages to prevent replay
    mapping(bytes32 => bool) public processedMessages;

    // Events
    event TokenWhitelisted(address indexed token);
    event TokenRemoved(address indexed token);
    event Deposit(address indexed user, address indexed token, uint256 amount);
    event Unlock(address indexed user, address indexed token, uint256 amount);
    event Withdraw(address indexed user, address indexed token, uint256 amount);
    event Claim(address indexed user, address indexed token, uint256 amount);
    event BridgeToSynthetic(address indexed user, address indexed token, uint256 amount, uint32 indexed destinationDomain);
    event UnlockFromMessage(address indexed user, address indexed token, uint256 amount, uint32 indexed sourceDomain);
    event DestinationConfigUpdated(uint32 indexed destinationDomain, address indexed destinationReceiver);
    event NonceIncremented(address indexed user, uint256 newNonce);

    modifier onlyWhitelistedToken(address token) {
        if (!whitelistedTokens[token] && token != address(0)) {
            revert TokenNotWhitelisted(token);
        }
        _;
    }

    modifier onlyMailbox() {
        if (msg.sender != address(mailbox)) revert OnlyMailbox();
        _;
    }

    constructor(
        address initialOwner,
        address _mailbox,
        uint32 _destinationDomain,
        address _destinationReceiver
    ) Ownable(initialOwner) {
        mailbox = IMailbox(_mailbox);
        localDomain = mailbox.localDomain();
        destinationDomain = _destinationDomain;
        destinationReceiver = _destinationReceiver;
    }

    /**
     * @dev Update destination chain configuration
     */
    function setDestinationConfig(uint32 _destinationDomain, address _destinationReceiver) external onlyOwner {
        destinationDomain = _destinationDomain;
        destinationReceiver = _destinationReceiver;
        emit DestinationConfigUpdated(_destinationDomain, _destinationReceiver);
    }

    /**
     * @dev Add whitelisted token with synthetic token mapping
     */
    function addToken(address sourceToken, address syntheticToken) external onlyOwner {
        if (whitelistedTokens[sourceToken]) {
            revert TokenAlreadyWhitelisted(sourceToken);
        }
        
        whitelistedTokens[sourceToken] = true;
        tokenList.push(sourceToken);
        sourceToSynthetic[sourceToken] = syntheticToken;
        syntheticToSource[syntheticToken] = sourceToken;
        
        emit TokenWhitelisted(sourceToken);
    }

    /**
     * @dev Remove whitelisted token
     */
    function removeToken(address token) external onlyOwner {
        if (!whitelistedTokens[token]) {
            revert TokenNotFound(token);
        }
        
        whitelistedTokens[token] = false;
        
        // Remove from tokenList array
        for (uint256 i = 0; i < tokenList.length; i++) {
            if (tokenList[i] == token) {
                tokenList[i] = tokenList[tokenList.length - 1];
                tokenList.pop();
                break;
            }
        }
        
        emit TokenRemoved(token);
    }

    /**
     * @dev Deposit tokens to vault (stores balance locally)
     */
    function deposit(address token, uint256 amount) external payable nonReentrant onlyWhitelistedToken(token) {
        if (amount == 0) {
            revert ZeroAmount();
        }

        if (token == address(0)) {
            // ETH deposit
            require(msg.value == amount, "Incorrect ETH amount sent");
        } else {
            // ERC20 deposit
            require(msg.value == 0, "No ETH should be sent for ERC20 deposit");
            IERC20(token).safeTransferFrom(msg.sender, address(this), amount);
        }

        balanceOf[msg.sender][token] += amount;
        
        emit Deposit(msg.sender, token, amount);
    }

    /**
     * @dev Bridge tokens to destination chain for synthetic minting
     * This sends a message to destination chain to mint synthetic tokens for the user
     */
    function bridgeToSynthetic(address token, uint256 amount) external nonReentrant onlyWhitelistedToken(token) {
        if (amount == 0) {
            revert ZeroAmount();
        }

        if (balanceOf[msg.sender][token] < amount) {
            revert InsufficientBalance(msg.sender, token, amount, balanceOf[msg.sender][token]);
        }

        // Lock tokens by moving to contract balance (keeping them locked)
        balanceOf[msg.sender][token] -= amount;

        // Get the synthetic token address
        address syntheticToken = sourceToSynthetic[token];
        if (syntheticToken == address(0)) {
            revert TokenNotFound(token);
        }

        // Get and increment user nonce automatically for replay protection
        uint256 currentNonce = userNonces[msg.sender]++;
        emit NonceIncremented(msg.sender, userNonces[msg.sender]);

        // Prepare cross-chain message to notify BalanceManager on destination chain
        DepositNotification memory message = DepositNotification({
            messageType: DEPOSIT_NOTIFICATION,
            syntheticToken: syntheticToken,
            user: msg.sender,
            amount: amount,
            sourceChainId: localDomain,
            nonce: currentNonce
        });

        bytes memory messageBody = abi.encode(message);
        bytes32 recipientAddress = bytes32(uint256(uint160(destinationReceiver)));

        // Send message to destination chain
        mailbox.dispatch(destinationDomain, recipientAddress, messageBody);

        emit BridgeToSynthetic(msg.sender, token, amount, destinationDomain);
    }

    /**
     * @dev Handle incoming cross-chain messages (from destination chain synthetic burn)
     * This unlocks tokens when synthetics are burned on destination chain
     */
    function handle(
        uint32 _origin,
        bytes32 _sender,
        bytes calldata _messageBody
    ) external onlyMailbox {
        // Decode message
        WithdrawMessage memory message = abi.decode(_messageBody, (WithdrawMessage));
        
        // Generate message ID for tracking
        bytes32 messageId = keccak256(abi.encodePacked(_origin, _sender, _messageBody));
        
        // Prevent replay attacks
        if (processedMessages[messageId]) revert InvalidMessage();
        processedMessages[messageId] = true;

        if (message.messageType == WITHDRAW_REQUEST) {
            _handleWithdrawRequest(message, _origin);
        } else {
            revert InvalidMessage();
        }
    }

    /**
     * @dev Handle withdraw request from Rari (synthetic burn → unlock original)
     */
    function _handleWithdrawRequest(WithdrawMessage memory message, uint32 sourceDomain) internal {
        // Get the source token from synthetic token mapping
        address sourceToken = syntheticToSource[message.syntheticToken];
        if (sourceToken == address(0)) {
            revert TokenNotFound(message.syntheticToken);
        }
        
        // Unlock tokens for the user
        unlockedBalanceOf[message.recipient][sourceToken] += message.amount;

        emit UnlockFromMessage(message.recipient, sourceToken, message.amount, sourceDomain);
    }

    /**
     * @dev Withdraw tokens from unlocked balance (direct transfer)
     */
    function withdraw(address token, uint256 amount) external nonReentrant {
        if (amount == 0) {
            revert ZeroAmount();
        }

        if (balanceOf[msg.sender][token] < amount) {
            revert InsufficientBalance(msg.sender, token, amount, balanceOf[msg.sender][token]);
        }

        balanceOf[msg.sender][token] -= amount;

        if (token == address(0)) {
            // ETH withdrawal
            payable(msg.sender).transfer(amount);
        } else {
            // ERC20 withdrawal
            IERC20(token).safeTransfer(msg.sender, amount);
        }

        emit Withdraw(msg.sender, token, amount);
    }

    /**
     * @dev Claim unlocked tokens (after synthetic burn on Rari)
     */
    function claim(address token, uint256 amount) external nonReentrant {
        if (amount == 0) {
            revert ZeroAmount();
        }

        if (unlockedBalanceOf[msg.sender][token] < amount) {
            revert InsufficientUnlockedBalance(msg.sender, token, amount, unlockedBalanceOf[msg.sender][token]);
        }

        unlockedBalanceOf[msg.sender][token] -= amount;

        if (token == address(0)) {
            payable(msg.sender).transfer(amount);
        } else {
            IERC20(token).safeTransfer(msg.sender, amount);
        }

        emit Claim(msg.sender, token, amount);
    }

    // View functions
    function getBalance(address user, address token) external view returns (uint256) {
        return balanceOf[user][token];
    }

    function getUnlockedBalance(address user, address token) external view returns (uint256) {
        return unlockedBalanceOf[user][token];
    }

    /**
     * @dev Get user's current nonce for replay protection
     */
    function getUserNonce(address user) external view returns (uint256) {
        return userNonces[user];
    }

    function isTokenWhitelisted(address token) external view returns (bool) {
        return whitelistedTokens[token] || token == address(0); // ETH is always allowed
    }

    function getWhitelistedTokens() external view returns (address[] memory) {
        return tokenList;
    }

    function getTokenCount() external view returns (uint256) {
        return tokenList.length;
    }

    function isMessageProcessed(bytes32 messageId) external view returns (bool) {
        return processedMessages[messageId];
    }
}