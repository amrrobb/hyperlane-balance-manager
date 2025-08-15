// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import "./SyntheticToken.sol";
import "./TokenRegistry.sol";
import "../lib/openzeppelin-contracts/contracts/access/Ownable.sol";

contract SyntheticTokenFactory is Ownable {
    // Custom errors
    error TokenAlreadyExists(address tokenAddress);
    error EmptySymbol();
    error EmptyName();
    error ArrayLengthMismatch();
    error RegistryNotSet();

    struct TokenInfo {
        string symbol;
        string name;
        uint8 decimals;
        bool exists;
    }

    // Primary mapping: address => token info (more gas efficient)
    mapping(address => TokenInfo) public syntheticTokens;

    // Secondary mapping: symbol => address (for UX convenience)
    mapping(string => address) public tokenAddressBySymbol;

    // Array of all synthetic token addresses
    address[] public tokenAddresses;

    // Token Registry for cross-chain mappings
    TokenRegistry public tokenRegistry;

    event SyntheticTokenCreated(
        string indexed symbol, address indexed tokenAddress, string name, uint8 decimals
    );

    event TokenRegistryUpdated(address indexed oldRegistry, address indexed newRegistry);

    constructor(
        address initialOwner,
        address _tokenRegistry
    ) Ownable(initialOwner) {
        tokenRegistry = TokenRegistry(_tokenRegistry);
    }

    /**
     * @dev Create a new synthetic token
     */
    function createSyntheticToken(
        string memory symbol,
        string memory name,
        uint8 decimals
    ) public onlyOwner returns (address) {
        if (bytes(symbol).length == 0) revert EmptySymbol();
        if (bytes(name).length == 0) revert EmptyName();
        if (address(tokenRegistry) == address(0)) revert RegistryNotSet();
        if (tokenAddressBySymbol[symbol] != address(0)) {
            revert TokenAlreadyExists(tokenAddressBySymbol[symbol]);
        }

        // Deploy new synthetic token with registry reference
        SyntheticToken syntheticToken = new SyntheticToken(
            name, 
            symbol, 
            decimals, 
            address(tokenRegistry)
        );

        address tokenAddress = address(syntheticToken);

        // Store in both mappings
        syntheticTokens[tokenAddress] =
            TokenInfo({symbol: symbol, name: name, decimals: decimals, exists: true});

        tokenAddressBySymbol[symbol] = tokenAddress;
        tokenAddresses.push(tokenAddress);

        // Register token in the registry
        tokenRegistry.registerSyntheticToken(tokenAddress);

        emit SyntheticTokenCreated(symbol, tokenAddress, name, decimals);

        return tokenAddress;
    }

    /**
     * @dev Update the token registry (only owner)
     */
    function setTokenRegistry(address _tokenRegistry) external onlyOwner {
        address oldRegistry = address(tokenRegistry);
        tokenRegistry = TokenRegistry(_tokenRegistry);
        emit TokenRegistryUpdated(oldRegistry, _tokenRegistry);
    }

    /**
     * @dev Get token info by address
     */
    function getTokenInfo(
        address tokenAddress
    ) external view returns (TokenInfo memory) {
        return syntheticTokens[tokenAddress];
    }

    /**
     * @dev Get token info by symbol
     */
    function getTokenInfo(
        string memory symbol
    ) external view returns (TokenInfo memory) {
        address tokenAddress = tokenAddressBySymbol[symbol];
        return syntheticTokens[tokenAddress];
    }

    /**
     * @dev Get all token addresses
     */
    function getAllTokenAddresses() external view returns (address[] memory) {
        return tokenAddresses;
    }

    /**
     * @dev Check if token exists (by address)
     */
    function tokenExists(
        address tokenAddress
    ) external view returns (bool) {
        return syntheticTokens[tokenAddress].exists;
    }

    /**
     * @dev Check if token exists (by symbol)
     */
    function tokenExists(
        string memory symbol
    ) external view returns (bool) {
        return tokenAddressBySymbol[symbol] != address(0);
    }

    /**
     * @dev Batch create multiple synthetic tokens
     */
    function batchCreateTokens(
        string[] memory symbols,
        string[] memory names,
        uint8[] memory decimalsArray
    ) external onlyOwner {
        if (symbols.length != names.length || names.length != decimalsArray.length) {
            revert ArrayLengthMismatch();
        }

        for (uint256 i = 0; i < symbols.length; i++) {
            if (tokenAddressBySymbol[symbols[i]] == address(0)) {
                createSyntheticToken(symbols[i], names[i], decimalsArray[i]);
            }
        }
    }
}
