// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "../lib/openzeppelin-contracts/contracts/access/Ownable.sol";
import "../lib/openzeppelin-contracts/contracts/utils/ReentrancyGuard.sol";
import "../lib/openzeppelin-contracts/contracts/token/ERC20/IERC20.sol";
import "../lib/openzeppelin-contracts/contracts/token/ERC20/utils/SafeERC20.sol";
import {IMailbox} from "../lib/hyperlane-monorepo/solidity/contracts/interfaces/IMailbox.sol";
import {IMessageRecipient} from "../lib/hyperlane-monorepo/solidity/contracts/interfaces/IMessageRecipient.sol";
import "./SyntheticToken.sol";
import "./TokenRegistry.sol";

/**
 * @title BalanceManager
 * @dev Host chain contract deployed on Rari that manages synthetic token balances for trading
 * Coordinates with ChainBalanceManager contracts on source chains for deposits/withdrawals
 */
contract BalanceManager is Ownable, ReentrancyGuard, IMessageRecipient {
    using SafeERC20 for IERC20;

    // Custom errors
    error TokenNotSupported(address token);
    error ZeroAmount();
    error InsufficientBalance(address user, address token, uint256 requested, uint256 available);
    error InsufficientSyntheticBalance(address user, address token, uint256 requested, uint256 available);
    error OnlyMailbox();
    error InvalidMessage();
    error ChainNotSupported(uint32 chainId);
    error UnauthorizedUser(address user);

    struct WithdrawMessage {
        uint8 messageType; // 1 = withdraw_request
        address syntheticToken;
        address recipient;
        uint256 amount;
        uint32 targetChainId;
        uint256 nonce; // Automatic nonce for replay protection
    }

    struct DepositMessage {
        uint8 messageType; // 2 = deposit_notification  
        address syntheticToken;
        address user;
        uint256 amount;
        uint32 sourceChainId;
        uint256 nonce; // Automatic nonce for replay protection
    }

    // Message types
    uint8 constant WITHDRAW_REQUEST = 1;
    uint8 constant DEPOSIT_NOTIFICATION = 2;

    // User synthetic token balances: user => tokenId => amount  
    mapping(address => mapping(uint256 => uint256)) public balanceOf;
    
    // Locked balances for trading: user => operator => tokenId => amount
    mapping(address => mapping(address => mapping(uint256 => uint256))) public lockedBalanceOf;
    
    // Authorized operators (DEX contracts, routers, etc.)
    mapping(address => bool) public authorizedOperators;
    
    // Token ID mapping: syntheticToken => tokenId
    mapping(address => uint256) public tokenToId;
    mapping(uint256 => address) public idToToken;
    uint256 public nextTokenId = 1;
    
    // Total supply tracking: tokenId => total amount
    mapping(uint256 => uint256) public totalDeposited;
    
    // User nonces for replay protection
    mapping(address => uint256) public userNonces;
    
    // Supported chains for withdrawals
    mapping(uint32 => bool) public supportedChains;
    uint32[] public chainList;
    
    // Supported synthetic tokens
    mapping(address => bool) public supportedTokens;
    address[] public tokenList;

    // Contract references
    IMailbox public immutable mailbox;
    TokenRegistry public immutable tokenRegistry;
    uint32 public immutable localDomain;

    // Chain Balance Manager addresses for cross-chain communication
    mapping(uint32 => address) public chainBalanceManagers;

    // Events
    event DepositProcessed(
        address indexed user,
        address indexed syntheticToken,
        uint256 amount,
        uint32 indexed sourceChainId
    );

    event WithdrawRequested(
        address indexed user,
        address indexed syntheticToken,
        uint256 amount,
        uint32 indexed targetChainId,
        address recipient
    );

    event BalanceUpdated(
        address indexed user,
        address indexed syntheticToken,
        uint256 newBalance
    );

    event ChainBalanceManagerSet(
        uint32 indexed chainId,
        address indexed manager
    );

    event SyntheticTokenAdded(address indexed token);
    event ChainAdded(uint32 indexed chainId);
    event NonceIncremented(address indexed user, uint256 newNonce);

    modifier onlyMailbox() {
        if (msg.sender != address(mailbox)) revert OnlyMailbox();
        _;
    }

    modifier onlySupportedToken(address token) {
        if (!supportedTokens[token]) revert TokenNotSupported(token);
        _;
    }

    modifier onlySupportedChain(uint32 chainId) {
        if (!supportedChains[chainId]) revert ChainNotSupported(chainId);
        _;
    }

    constructor(
        address _mailbox,
        address _tokenRegistry,
        address initialOwner
    ) Ownable(initialOwner) {
        mailbox = IMailbox(_mailbox);
        tokenRegistry = TokenRegistry(_tokenRegistry);
        localDomain = mailbox.localDomain();
    }

    /**
     * @dev Set authorized operator (DEX, Router, etc.)
     */
    function setAuthorizedOperator(address operator, bool approved) external onlyOwner {
        authorizedOperators[operator] = approved;
    }

    /**
     * @dev Add a synthetic token for trading
     */
    function addSyntheticToken(address syntheticToken) external onlyOwner {
        if (!tokenRegistry.isRegisteredToken(syntheticToken)) {
            revert TokenNotSupported(syntheticToken);
        }
        
        if (tokenToId[syntheticToken] == 0) {
            uint256 tokenId = nextTokenId++;
            tokenToId[syntheticToken] = tokenId;
            idToToken[tokenId] = syntheticToken;
            supportedTokens[syntheticToken] = true;
            tokenList.push(syntheticToken);
            emit SyntheticTokenAdded(syntheticToken);
        }
    }

    /**
     * @dev Add a supported chain for withdrawals
     */
    function addSupportedChain(uint32 chainId, address chainBalanceManager) external onlyOwner {
        if (!supportedChains[chainId]) {
            supportedChains[chainId] = true;
            chainList.push(chainId);
            emit ChainAdded(chainId);
        }
        
        chainBalanceManagers[chainId] = chainBalanceManager;
        emit ChainBalanceManagerSet(chainId, chainBalanceManager);
    }

    /**
     * @dev Handle incoming cross-chain messages from ChainBalanceManager contracts
     */
    function handle(
        uint32 _origin,
        bytes32 _sender,
        bytes calldata _messageBody
    ) external onlyMailbox {
        // Verify sender is authorized ChainBalanceManager
        address expectedSender = chainBalanceManagers[_origin];
        if (expectedSender == address(0) || _sender != bytes32(uint256(uint160(expectedSender)))) {
            revert InvalidMessage();
        }

        // Decode message type
        uint8 messageType = abi.decode(_messageBody, (uint8));

        if (messageType == DEPOSIT_NOTIFICATION) {
            _handleDepositNotification(_origin, _messageBody);
        } else {
            revert InvalidMessage();
        }
    }

    /**
     * @dev Process deposit notification from source chain
     */
    function _handleDepositNotification(uint32 sourceChainId, bytes calldata messageBody) internal {
        DepositMessage memory message = abi.decode(messageBody, (DepositMessage));
        
        uint256 tokenId = tokenToId[message.syntheticToken];
        if (tokenId == 0) {
            revert TokenNotSupported(message.syntheticToken);
        }
        
        if (message.amount == 0) revert ZeroAmount();

        // Update user balance using tokenId
        balanceOf[message.user][tokenId] += message.amount;
        totalDeposited[tokenId] += message.amount;

        emit DepositProcessed(
            message.user,
            message.syntheticToken,
            message.amount,
            sourceChainId
        );

        emit BalanceUpdated(
            message.user,
            message.syntheticToken,
            balanceOf[message.user][tokenId]
        );
    }

    /**
     * @dev User requests withdrawal to specific chain
     */
    function requestWithdraw(
        address syntheticToken,
        uint256 amount,
        uint32 targetChainId,
        address recipient
    ) external nonReentrant onlySupportedToken(syntheticToken) onlySupportedChain(targetChainId) {
        if (amount == 0) revert ZeroAmount();
        if (recipient == address(0)) revert UnauthorizedUser(recipient);

        uint256 tokenId = tokenToId[syntheticToken];
        if (tokenId == 0) {
            revert TokenNotSupported(syntheticToken);
        }

        uint256 userBalance = balanceOf[msg.sender][tokenId];
        if (userBalance < amount) {
            revert InsufficientBalance(msg.sender, syntheticToken, amount, userBalance);
        }

        // Verify the target chain supports this synthetic token
        if (!tokenRegistry.isMappingActive(syntheticToken, targetChainId)) {
            revert ChainNotSupported(targetChainId);
        }

        // Update user balance
        balanceOf[msg.sender][tokenId] -= amount;
        totalDeposited[tokenId] -= amount;

        // Get and increment user nonce automatically for replay protection
        uint256 currentNonce = userNonces[msg.sender]++;
        emit NonceIncremented(msg.sender, userNonces[msg.sender]);

        // Send cross-chain message to ChainBalanceManager
        WithdrawMessage memory message = WithdrawMessage({
            messageType: WITHDRAW_REQUEST,
            syntheticToken: syntheticToken,
            recipient: recipient,
            amount: amount,
            targetChainId: targetChainId,
            nonce: currentNonce
        });

        _sendWithdrawMessage(targetChainId, message);

        emit WithdrawRequested(msg.sender, syntheticToken, amount, targetChainId, recipient);
        emit BalanceUpdated(
            msg.sender,
            syntheticToken,
            balanceOf[msg.sender][tokenId]
        );
    }

    /**
     * @dev Internal function to send withdrawal message
     */
    function _sendWithdrawMessage(uint32 targetChainId, WithdrawMessage memory message) internal {
        bytes memory messageBody = abi.encode(message);
        bytes32 recipient = bytes32(uint256(uint160(chainBalanceManagers[targetChainId])));
        
        mailbox.dispatch(targetChainId, recipient, messageBody);
    }

    /**
     * @dev Transfer tokens between users (for authorized operators like DEX)
     */
    function transferFrom(
        address from,
        address to,
        address syntheticToken,
        uint256 amount
    ) external nonReentrant {
        if (!authorizedOperators[msg.sender]) {
            revert UnauthorizedUser(msg.sender);
        }
        
        uint256 tokenId = tokenToId[syntheticToken];
        if (tokenId == 0) {
            revert TokenNotSupported(syntheticToken);
        }
        
        if (amount == 0) revert ZeroAmount();
        
        uint256 fromBalance = balanceOf[from][tokenId];
        if (fromBalance < amount) {
            revert InsufficientBalance(from, syntheticToken, amount, fromBalance);
        }

        balanceOf[from][tokenId] -= amount;
        balanceOf[to][tokenId] += amount;

        emit BalanceUpdated(from, syntheticToken, balanceOf[from][tokenId]);
        emit BalanceUpdated(to, syntheticToken, balanceOf[to][tokenId]);
    }

    /**
     * @dev Lock tokens for trading orders (authorized operators only)
     */
    function lockTokens(
        address user,
        address syntheticToken,
        uint256 amount
    ) external nonReentrant {
        if (!authorizedOperators[msg.sender]) {
            revert UnauthorizedUser(msg.sender);
        }
        
        uint256 tokenId = tokenToId[syntheticToken];
        if (tokenId == 0) {
            revert TokenNotSupported(syntheticToken);
        }
        
        if (amount == 0) revert ZeroAmount();
        
        uint256 userBalance = balanceOf[user][tokenId];
        if (userBalance < amount) {
            revert InsufficientBalance(user, syntheticToken, amount, userBalance);
        }

        balanceOf[user][tokenId] -= amount;
        lockedBalanceOf[user][msg.sender][tokenId] += amount;

        emit BalanceUpdated(user, syntheticToken, balanceOf[user][tokenId]);
    }

    /**
     * @dev Unlock tokens from trading orders (authorized operators only)
     */
    function unlockTokens(
        address user,
        address syntheticToken,
        uint256 amount
    ) external nonReentrant {
        if (!authorizedOperators[msg.sender]) {
            revert UnauthorizedUser(msg.sender);
        }
        
        uint256 tokenId = tokenToId[syntheticToken];
        if (tokenId == 0) {
            revert TokenNotSupported(syntheticToken);
        }
        
        if (amount == 0) revert ZeroAmount();
        
        uint256 lockedBalance = lockedBalanceOf[user][msg.sender][tokenId];
        if (lockedBalance < amount) {
            revert InsufficientBalance(user, syntheticToken, amount, lockedBalance);
        }

        lockedBalanceOf[user][msg.sender][tokenId] -= amount;
        balanceOf[user][tokenId] += amount;

        emit BalanceUpdated(user, syntheticToken, balanceOf[user][tokenId]);
    }

    /**
     * @dev Get user balance for specific synthetic token
     */
    function getUserBalance(address user, address syntheticToken) external view returns (uint256) {
        uint256 tokenId = tokenToId[syntheticToken];
        return balanceOf[user][tokenId];
    }

    /**
     * @dev Get user locked balance for specific synthetic token and operator
     */
    function getUserLockedBalance(
        address user, 
        address operator, 
        address syntheticToken
    ) external view returns (uint256) {
        uint256 tokenId = tokenToId[syntheticToken];
        return lockedBalanceOf[user][operator][tokenId];
    }

    /**
     * @dev Get all user balances for all supported tokens
     */
    function getAllUserBalances(address user) external view returns (
        address[] memory tokens,
        uint256[] memory balances
    ) {
        tokens = new address[](tokenList.length);
        balances = new uint256[](tokenList.length);
        
        for (uint256 i = 0; i < tokenList.length; i++) {
            tokens[i] = tokenList[i];
            uint256 tokenId = tokenToId[tokenList[i]];
            balances[i] = balanceOf[user][tokenId];
        }
    }

    /**
     * @dev Get total deposited amount for specific token
     */
    function getTotalDeposited(address syntheticToken) external view returns (uint256) {
        uint256 tokenId = tokenToId[syntheticToken];
        return totalDeposited[tokenId];
    }

    /**
     * @dev Get all supported chains
     */
    function getSupportedChains() external view returns (uint32[] memory) {
        return chainList;
    }

    /**
     * @dev Get all supported tokens
     */
    function getSupportedTokens() external view returns (address[] memory) {
        return tokenList;
    }

    /**
     * @dev Check if user has sufficient balance for trading
     */
    function hasSufficientBalance(
        address user,
        address syntheticToken,
        uint256 amount
    ) external view returns (bool) {
        uint256 tokenId = tokenToId[syntheticToken];
        return balanceOf[user][tokenId] >= amount;
    }

    /**
     * @dev Emergency function to pause deposits (only owner)
     */
    function pauseChain(uint32 chainId) external onlyOwner {
        supportedChains[chainId] = false;
    }

    /**
     * @dev Re-enable deposits for a chain (only owner)
     */
    function unpauseChain(uint32 chainId) external onlyOwner {
        supportedChains[chainId] = true;
    }

    /**
     * @dev Get user's current nonce for replay protection
     */
    function getUserNonce(address user) external view returns (uint256) {
        return userNonces[user];
    }
}