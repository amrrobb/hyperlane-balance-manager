// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import "../lib/openzeppelin-contracts/contracts/token/ERC20/ERC20.sol";
import "./TokenRegistry.sol";

contract SyntheticToken is ERC20 {
    // Custom errors
    error OnlyRegistryOwner();
    error RegistryNotSet();

    // Standard decimals for this synthetic token
    uint8 private _decimals;
    
    // Reference to the TokenRegistry
    TokenRegistry public immutable tokenRegistry;

    event Minted(address indexed to, uint256 amount, uint32 indexed sourceChain);
    event Burned(address indexed from, uint256 amount, uint32 indexed targetChain);

    modifier onlyRegistryOwner() {
        if (address(tokenRegistry) == address(0)) revert RegistryNotSet();
        if (msg.sender != tokenRegistry.owner()) revert OnlyRegistryOwner();
        _;
    }

    constructor(
        string memory name,
        string memory symbol,
        uint8 decimals_,
        address _tokenRegistry
    ) ERC20(name, symbol) {
        _decimals = decimals_;
        tokenRegistry = TokenRegistry(_tokenRegistry);
    }

    function decimals() public view override returns (uint8) {
        return _decimals;
    }

    /**
     * @dev Convert amount from source chain decimals to synthetic token decimals
     */
    function convertToSynthetic(
        uint256 sourceAmount,
        uint32 sourceChainId
    ) public view returns (uint256) {
        return tokenRegistry.convertToSyntheticAmount(address(this), sourceChainId, sourceAmount);
    }

    /**
     * @dev Convert amount from synthetic token decimals to target chain decimals
     */
    function convertFromSynthetic(
        uint256 syntheticAmount,
        uint32 targetChainId
    ) public view returns (uint256) {
        return tokenRegistry.convertToSourceAmount(address(this), targetChainId, syntheticAmount);
    }

    /**
     * @dev Mint tokens (called by registry owner or authorized contracts)
     * @param to Address to mint tokens to
     * @param amount Amount of tokens to mint
     * @param sourceChainId Chain ID where original tokens are locked
     */
    function mint(
        address to,
        uint256 amount,
        uint32 sourceChainId
    ) external onlyRegistryOwner {
        _mint(to, amount);
        
        emit Minted(to, amount, sourceChainId);
    }

    /**
     * @dev Burn tokens (called by registry owner or authorized contracts)
     * @param from Address to burn tokens from
     * @param amount Amount of tokens to burn
     * @param targetChainId Chain ID where original tokens should be unlocked
     */
    function burn(
        address from,
        uint256 amount,
        uint32 targetChainId
    ) external onlyRegistryOwner returns (uint256 originalAmount) {
        _burn(from, amount);
        
        originalAmount = convertFromSynthetic(amount, targetChainId);
        
        emit Burned(from, amount, targetChainId);
    }

    /**
     * @dev Get all supported chain IDs
     */
    function getSupportedChains() external view returns (uint32[] memory) {
        return tokenRegistry.getSupportedChains(address(this));
    }

    /**
     * @dev Check if a chain is supported
     */
    function isChainSupported(uint32 chainId) external view returns (bool) {
        return tokenRegistry.isMappingActive(address(this), chainId);
    }

    /**
     * @dev Get source token info for a chain
     */
    function getSourceToken(uint32 chainId) external view returns (TokenRegistry.TokenMapping memory) {
        return tokenRegistry.getTokenMapping(address(this), chainId);
    }
}