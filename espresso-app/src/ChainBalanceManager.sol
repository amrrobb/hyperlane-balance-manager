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

    struct BridgeMessage {
        uint8 messageType; // 1 = unlock_request
        address token;
        address recipient;
        uint256 amount;
    }

    // Message types
    uint8 constant UNLOCK_REQUEST = 1;

    // User balances: user => token => amount
    mapping(address => mapping(address => uint256)) public balanceOf;
    
    // Unlocked balances (ready for withdrawal): user => token => amount
    mapping(address => mapping(address => uint256)) public unlockedBalanceOf;
    
    // Whitelisted tokens
    mapping(address => bool) public whitelistedTokens;
    address[] public tokenList;

    // Hyperlane integration
    IMailbox public immutable mailbox;
    uint32 public immutable localDomain;
    uint32 public rariDomain; // Target domain for synthetic minting
    address public rariReceiver; // BridgeSyntheticTokenReceiver on Rari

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
    event RariConfigUpdated(uint32 indexed rariDomain, address indexed rariReceiver);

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
        uint32 _rariDomain,
        address _rariReceiver
    ) Ownable(initialOwner) {
        mailbox = IMailbox(_mailbox);
        localDomain = mailbox.localDomain();
        rariDomain = _rariDomain;
        rariReceiver = _rariReceiver;
    }

    /**
     * @dev Update Rari configuration
     */
    function setRariConfig(uint32 _rariDomain, address _rariReceiver) external onlyOwner {
        rariDomain = _rariDomain;
        rariReceiver = _rariReceiver;
        emit RariConfigUpdated(_rariDomain, _rariReceiver);
    }

    /**
     * @dev Add whitelisted token
     */
    function addToken(address token) external onlyOwner {
        if (whitelistedTokens[token]) {
            revert TokenAlreadyWhitelisted(token);
        }
        
        whitelistedTokens[token] = true;
        tokenList.push(token);
        
        emit TokenWhitelisted(token);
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
     * @dev Bridge tokens to Rari for synthetic minting
     * This sends a message to Rari to mint synthetic tokens for the user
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

        // Prepare cross-chain message to mint synthetics on Rari
        BridgeMessage memory message = BridgeMessage({
            messageType: UNLOCK_REQUEST, // This will be handled as mint request on Rari
            token: token,
            recipient: msg.sender,
            amount: amount
        });

        bytes memory messageBody = abi.encode(message);
        bytes32 recipientAddress = bytes32(uint256(uint160(rariReceiver)));

        // Send message to Rari
        mailbox.dispatch(rariDomain, recipientAddress, messageBody);

        emit BridgeToSynthetic(msg.sender, token, amount, rariDomain);
    }

    /**
     * @dev Handle incoming cross-chain messages (from Rari synthetic burn)
     * This unlocks tokens when synthetics are burned on Rari
     */
    function handle(
        uint32 _origin,
        bytes32 _sender,
        bytes calldata _messageBody
    ) external onlyMailbox {
        // Decode message
        BridgeMessage memory message = abi.decode(_messageBody, (BridgeMessage));
        
        // Generate message ID for tracking
        bytes32 messageId = keccak256(abi.encodePacked(_origin, _sender, _messageBody));
        
        // Prevent replay attacks
        if (processedMessages[messageId]) revert InvalidMessage();
        processedMessages[messageId] = true;

        if (message.messageType == UNLOCK_REQUEST) {
            _handleUnlockRequest(message, _origin);
        } else {
            revert InvalidMessage();
        }
    }

    /**
     * @dev Handle unlock request from Rari (synthetic burn → unlock original)
     */
    function _handleUnlockRequest(BridgeMessage memory message, uint32 sourceDomain) internal {
        // Unlock tokens for the user
        unlockedBalanceOf[message.recipient][message.token] += message.amount;

        emit UnlockFromMessage(message.recipient, message.token, message.amount, sourceDomain);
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