// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

// /**
//  * ⚠️ DEPRECATED CONTRACT - DO NOT DEPLOY ⚠️
//  *
//  * This contract has been REPLACED by the GTX-style architecture:
//  * - BalanceManager (Host chain - Rari)
//  * - ChainBalanceManager (Source chains - Arbitrum, Rise, Appchain)
//  *
//  * MIGRATION REASON:
//  * - Old: Direct token locking/minting bridge pattern
//  * - New: GTX account-based trading with automatic nonce protection
//  *
//  * This file is preserved for reference and will be removed in future cleanup.
//  *
//  * Last used: Pre-GTX implementation
//  * Replaced by: BalanceManager + ChainBalanceManager architecture
//  * Status: OBSOLETE
//  */
// import {IMailbox} from "../lib/hyperlane-monorepo/solidity/contracts/interfaces/IMailbox.sol";
// import "../lib/openzeppelin-contracts/contracts/access/Ownable.sol";
// import "../lib/openzeppelin-contracts/contracts/token/ERC20/IERC20.sol";
// import "../lib/openzeppelin-contracts/contracts/token/ERC20/utils/SafeERC20.sol";
// import "./TokenRegistry.sol";
// import "./SyntheticToken.sol";

// contract SyntheticTokenBridge is Ownable {
//     using SafeERC20 for IERC20;

//     // Custom errors
//     error InvalidMailbox();
//     error InvalidRegistry();
//     error UnsupportedChain(uint32 chainId);
//     error TokenNotSupported(address token);
//     error InsufficientBalance(uint256 requested, uint256 available);
//     error InvalidMessage();
//     error OnlyMailbox();

//     struct BridgeMessage {
//         uint8 messageType; // 1 = mint, 2 = burn
//         address token; // synthetic token address on destination
//         address recipient;
//         uint256 amount;
//         uint32 sourceChain;
//     }

//     // Message types
//     uint8 constant MINT_MESSAGE = 1;
//     uint8 constant BURN_MESSAGE = 2;

//     IMailbox public immutable mailbox;
//     TokenRegistry public immutable tokenRegistry;
//     uint32 public immutable localDomain;

//     // Track processed messages to prevent replay
//     mapping(bytes32 => bool) public processedMessages;

//     event TokensLocked(
//         address indexed token,
//         address indexed sender,
//         uint256 amount,
//         uint32 indexed destinationChain,
//         address recipient
//     );

//     event TokensUnlocked(
//         address indexed token, address indexed recipient, uint256 amount, uint32 indexed sourceChain
//     );

//     event SyntheticTokensMinted(
//         address indexed syntheticToken,
//         address indexed recipient,
//         uint256 amount,
//         uint32 indexed sourceChain
//     );

//     event SyntheticTokensBurned(
//         address indexed syntheticToken,
//         address indexed sender,
//         uint256 amount,
//         uint32 indexed destinationChain
//     );

//     event CrossChainMessageSent(
//         uint32 indexed destinationChain, bytes32 indexed messageId, uint8 messageType
//     );

//     event CrossChainMessageReceived(
//         uint32 indexed sourceChain, bytes32 indexed messageId, uint8 messageType
//     );

//     modifier onlyMailbox() {
//         if (msg.sender != address(mailbox)) revert OnlyMailbox();
//         _;
//     }

//     constructor(
//         address _mailbox,
//         address _tokenRegistry,
//         address initialOwner
//     ) Ownable(initialOwner) {
//         if (_mailbox == address(0)) revert InvalidMailbox();
//         if (_tokenRegistry == address(0)) revert InvalidRegistry();

//         mailbox = IMailbox(_mailbox);
//         tokenRegistry = TokenRegistry(_tokenRegistry);
//         localDomain = mailbox.localDomain();
//     }

//     /**
//      * @dev Lock tokens on source chain and trigger cross-chain mint
//      * Called by users wanting to bridge tokens TO synthetic tokens
//      */
//     function lockAndMint(
//         address sourceToken,
//         uint256 amount,
//         uint32 destinationChain,
//         address recipient
//     ) external {
//         // Get the synthetic token for this source token
//         address syntheticToken = tokenRegistry.getSyntheticToken(localDomain, sourceToken);
//         if (syntheticToken == address(0)) revert TokenNotSupported(sourceToken);

//         // Verify tokenMapping is active on source chain
//         if (!tokenRegistry.isMappingActive(syntheticToken, localDomain)) {
//             revert UnsupportedChain(localDomain);
//         }

//         // Verify destination chain supports this synthetic token
//         if (!tokenRegistry.isMappingActive(syntheticToken, destinationChain)) {
//             revert UnsupportedChain(destinationChain);
//         }

//         // Lock source tokens
//         IERC20(sourceToken).safeTransferFrom(msg.sender, address(this), amount);

//         // Prepare cross-chain message
//         BridgeMessage memory message = BridgeMessage({
//             messageType: MINT_MESSAGE,
//             token: syntheticToken,
//             recipient: recipient,
//             amount: amount,
//             sourceChain: localDomain
//         });

//         // Send cross-chain message
//         bytes32 messageId = _sendMessage(destinationChain, message);

//         emit TokensLocked(sourceToken, msg.sender, amount, destinationChain, recipient);
//         emit CrossChainMessageSent(destinationChain, messageId, MINT_MESSAGE);
//     }

//     /**
//      * @dev Burn synthetic tokens and trigger cross-chain unlock
//      * Called by users wanting to bridge FROM synthetic tokens back to original
//      */
//     function burnAndUnlock(
//         address syntheticToken,
//         uint256 amount,
//         uint32 destinationChain,
//         address recipient
//     ) external payable {
//         // Verify this is a registered synthetic token
//         if (!tokenRegistry.isRegisteredToken(syntheticToken)) {
//             revert TokenNotSupported(syntheticToken);
//         }

//         // Verify tokenMapping exists for destination chain
//         if (!tokenRegistry.isMappingActive(syntheticToken, destinationChain)) {
//             revert UnsupportedChain(destinationChain);
//         }

//         // Burn synthetic tokens (will call our contract as registry owner)
//         uint256 originalAmount =
//             SyntheticToken(syntheticToken).burn(msg.sender, amount, destinationChain);

//         // Prepare cross-chain message
//         BridgeMessage memory message = BridgeMessage({
//             messageType: BURN_MESSAGE,
//             token: syntheticToken,
//             recipient: recipient,
//             amount: originalAmount,
//             sourceChain: localDomain
//         });

//         // Send cross-chain message
//         bytes32 messageId = _sendMessage(destinationChain, message);

//         emit SyntheticTokensBurned(syntheticToken, msg.sender, amount, destinationChain);
//         emit CrossChainMessageSent(destinationChain, messageId, BURN_MESSAGE);
//     }

//     /**
//      * @dev Handle incoming cross-chain messages (called by Hyperlane mailbox)
//      */
//     function handle(
//         uint32 _origin,
//         bytes32 _sender,
//         bytes calldata _messageBody
//     ) external onlyMailbox {
//         // Decode message
//         BridgeMessage memory message = abi.decode(_messageBody, (BridgeMessage));

//         // Generate message ID for tracking
//         bytes32 messageId = keccak256(abi.encodePacked(_origin, _sender, _messageBody));

//         // Prevent replay attacks
//         if (processedMessages[messageId]) revert InvalidMessage();
//         processedMessages[messageId] = true;

//         if (message.messageType == MINT_MESSAGE) {
//             _handleMintMessage(message, _origin, messageId);
//         } else if (message.messageType == BURN_MESSAGE) {
//             _handleBurnMessage(message, _origin, messageId);
//         } else {
//             revert InvalidMessage();
//         }
//     }

//     /**
//      * @dev Handle mint message - mint synthetic tokens
//      */
//     function _handleMintMessage(
//         BridgeMessage memory message,
//         uint32 sourceChain,
//         bytes32 messageId
//     ) internal {
//         // Mint synthetic tokens
//         SyntheticToken(message.token).mint(message.recipient, message.amount, sourceChain);

//         emit SyntheticTokensMinted(message.token, message.recipient, message.amount, sourceChain);
//         emit CrossChainMessageReceived(sourceChain, messageId, MINT_MESSAGE);
//     }

//     /**
//      * @dev Handle burn message - unlock original tokens
//      */
//     function _handleBurnMessage(
//         BridgeMessage memory message,
//         uint32 sourceChain,
//         bytes32 messageId
//     ) internal {
//         // Get the source token for this synthetic token on the source chain
//         TokenRegistry.TokenMapping memory tokenMapping =
//             tokenRegistry.getTokenMapping(message.token, sourceChain);

//         // Unlock original tokens
//         IERC20(tokenMapping.sourceToken).safeTransfer(message.recipient, message.amount);

//         emit TokensUnlocked(
//             tokenMapping.sourceToken, message.recipient, message.amount, sourceChain
//         );
//         emit CrossChainMessageReceived(sourceChain, messageId, BURN_MESSAGE);
//     }

//     /**
//      * @dev Send cross-chain message via Hyperlane
//      */
//     function _sendMessage(
//         uint32 destinationChain,
//         BridgeMessage memory message
//     ) internal returns (bytes32 messageId) {
//         bytes memory messageBody = abi.encode(message);

//         // Convert destination chain to bytes32 (recipient address is this contract on destination)
//         bytes32 recipientAddress = bytes32(uint256(uint160(address(this))));

//         messageId = mailbox.dispatch(destinationChain, recipientAddress, messageBody);
//     }

//     /**
//      * @dev Emergency function to withdraw locked tokens (only owner)
//      */
//     function emergencyWithdraw(address token, address to, uint256 amount) external onlyOwner {
//         IERC20(token).safeTransfer(to, amount);
//     }

//     /**
//      * @dev Get locked token balance
//      */
//     function getLockedBalance(
//         address token
//     ) external view returns (uint256) {
//         return IERC20(token).balanceOf(address(this));
//     }

//     /**
//      * @dev Check if message has been processed
//      */
//     function isMessageProcessed(
//         bytes32 messageId
//     ) external view returns (bool) {
//         return processedMessages[messageId];
//     }
// }
