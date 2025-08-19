// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title HyperlaneMessages
 * @dev Standardized message structs for Hyperlane cross-chain communication
 * This library ensures encoding/decoding compatibility between BalanceManager and ChainBalanceManager
 */
library HyperlaneMessages {
    // Message type constants
    uint8 constant WITHDRAW_MESSAGE = 1;
    uint8 constant DEPOSIT_MESSAGE = 2;
    
    /**
     * @dev Withdraw message sent from BalanceManager (Rari) to ChainBalanceManager (source chain)
     * Used when users want to withdraw synthetic tokens back to original tokens
     */
    struct WithdrawMessage {
        uint8 messageType;      // WITHDRAW_MESSAGE = 1
        address syntheticToken; // gsUSDT, gsWETH, etc. on Rari
        address recipient;      // User's address on target chain
        uint256 amount;         // Amount to withdraw
        uint32 targetChainId;   // Destination chain domain ID
        uint256 nonce;          // Replay protection nonce
    }
    
    /**
     * @dev Deposit message sent from ChainBalanceManager (source chain) to BalanceManager (Rari)
     * Used when users lock tokens on source chain and want synthetic tokens minted on Rari
     */
    struct DepositMessage {
        uint8 messageType;      // DEPOSIT_MESSAGE = 2
        address syntheticToken; // gsUSDT, gsWETH, etc. on Rari
        address user;           // User's address (same across all chains)
        uint256 amount;         // Amount deposited
        uint32 sourceChainId;   // Source chain domain ID
        uint256 nonce;          // Replay protection nonce
    }
}