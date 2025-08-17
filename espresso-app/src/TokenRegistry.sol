// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import "../lib/openzeppelin-contracts/contracts/access/Ownable.sol";
import "./HelperTestnet.sol";

contract TokenRegistry is Ownable {
    // Custom errors
    error TokenMappingNotExists(address syntheticToken, uint32 chainId);
    error TokenMappingAlreadyExists(address syntheticToken, uint32 chainId);
    error InvalidSyntheticToken(address syntheticToken);
    error ChainNotSupported(uint32 chainId);
    error InvalidSourceToken(address sourceToken);
    error MappingNotActive(address syntheticToken, uint32 chainId);

    struct TokenMapping {
        address sourceToken;
        uint8 sourceDecimals;
        uint8 syntheticDecimals;
        bool isActive;
        string sourceSymbol;
    }

    // syntheticToken => chainId => TokenMapping
    mapping(address => mapping(uint32 => TokenMapping)) public mappings;
    
    // syntheticToken => array of supported chainIds
    mapping(address => uint32[]) public supportedChains;
    
    // chainId => sourceToken => syntheticToken (reverse lookup)
    mapping(uint32 => mapping(address => address)) public sourceToSynthetic;
    
    // Track all registered synthetic tokens
    address[] public registeredTokens;
    mapping(address => bool) public isRegisteredToken;

    // Reference to chain helper for validation
    HelperTestnet public immutable chainHelper;

    event TokenMappingAdded(
        address indexed syntheticToken,
        uint32 indexed chainId,
        address indexed sourceToken,
        uint8 sourceDecimals,
        uint8 syntheticDecimals,
        string sourceSymbol
    );

    event TokenMappingUpdated(
        address indexed syntheticToken,
        uint32 indexed chainId,
        address indexed sourceToken,
        uint8 sourceDecimals,
        uint8 syntheticDecimals
    );

    event TokenMappingToggled(
        address indexed syntheticToken,
        uint32 indexed chainId,
        bool isActive
    );

    event SyntheticTokenRegistered(address indexed syntheticToken);

    constructor(address initialOwner, address _chainHelper) Ownable(initialOwner) {
        chainHelper = HelperTestnet(_chainHelper);
    }

    /**
     * @dev Register a synthetic token in the registry
     */
    function registerSyntheticToken(address syntheticToken) external onlyOwner {
        if (syntheticToken == address(0)) revert InvalidSyntheticToken(syntheticToken);
        
        if (!isRegisteredToken[syntheticToken]) {
            isRegisteredToken[syntheticToken] = true;
            registeredTokens.push(syntheticToken);
            emit SyntheticTokenRegistered(syntheticToken);
        }
    }

    /**
     * @dev Add a token mapping between synthetic token and source token
     */
    function addTokenMapping(
        address syntheticToken,
        uint32 chainId,
        address sourceToken,
        uint8 sourceDecimals,
        uint8 syntheticDecimals,
        string memory sourceSymbol
    ) external onlyOwner {
        if (!isRegisteredToken[syntheticToken]) revert InvalidSyntheticToken(syntheticToken);
        if (!chainHelper.chainExists(chainId)) revert ChainNotSupported(chainId);
        if (sourceToken == address(0)) revert InvalidSourceToken(sourceToken);
        
        if (mappings[syntheticToken][chainId].sourceToken != address(0)) {
            revert TokenMappingAlreadyExists(syntheticToken, chainId);
        }

        mappings[syntheticToken][chainId] = TokenMapping({
            sourceToken: sourceToken,
            sourceDecimals: sourceDecimals,
            syntheticDecimals: syntheticDecimals,
            isActive: true,
            sourceSymbol: sourceSymbol
        });

        supportedChains[syntheticToken].push(chainId);
        sourceToSynthetic[chainId][sourceToken] = syntheticToken;

        emit TokenMappingAdded(
            syntheticToken,
            chainId,
            sourceToken,
            sourceDecimals,
            syntheticDecimals,
            sourceSymbol
        );
    }

    /**
     * @dev Update an existing token mapping
     */
    function updateTokenMapping(
        address syntheticToken,
        uint32 chainId,
        address sourceToken,
        uint8 sourceDecimals,
        uint8 syntheticDecimals
    ) external onlyOwner {
        if (mappings[syntheticToken][chainId].sourceToken == address(0)) {
            revert TokenMappingNotExists(syntheticToken, chainId);
        }

        // Update reverse lookup if source token changed
        address oldSourceToken = mappings[syntheticToken][chainId].sourceToken;
        if (oldSourceToken != sourceToken) {
            delete sourceToSynthetic[chainId][oldSourceToken];
            sourceToSynthetic[chainId][sourceToken] = syntheticToken;
        }

        mappings[syntheticToken][chainId].sourceToken = sourceToken;
        mappings[syntheticToken][chainId].sourceDecimals = sourceDecimals;
        mappings[syntheticToken][chainId].syntheticDecimals = syntheticDecimals;

        emit TokenMappingUpdated(
            syntheticToken,
            chainId,
            sourceToken,
            sourceDecimals,
            syntheticDecimals
        );
    }

    /**
     * @dev Toggle active status of a token mapping
     */
    function toggleTokenMapping(
        address syntheticToken,
        uint32 chainId
    ) external onlyOwner {
        if (mappings[syntheticToken][chainId].sourceToken == address(0)) {
            revert TokenMappingNotExists(syntheticToken, chainId);
        }

        mappings[syntheticToken][chainId].isActive = !mappings[syntheticToken][chainId].isActive;

        emit TokenMappingToggled(
            syntheticToken,
            chainId,
            mappings[syntheticToken][chainId].isActive
        );
    }

    /**
     * @dev Get token mapping for synthetic token on specific chain
     */
    function getTokenMapping(
        address syntheticToken,
        uint32 chainId
    ) external view returns (TokenMapping memory) {
        TokenMapping memory tokenMapping = mappings[syntheticToken][chainId];
        if (tokenMapping.sourceToken == address(0)) {
            revert TokenMappingNotExists(syntheticToken, chainId);
        }
        return tokenMapping;
    }

    /**
     * @dev Get synthetic token from source token and chain
     */
    function getSyntheticToken(
        uint32 chainId,
        address sourceToken
    ) external view returns (address) {
        return sourceToSynthetic[chainId][sourceToken];
    }

    /**
     * @dev Get all supported chains for a synthetic token
     */
    function getSupportedChains(
        address syntheticToken
    ) external view returns (uint32[] memory) {
        return supportedChains[syntheticToken];
    }

    /**
     * @dev Get all registered synthetic tokens
     */
    function getRegisteredTokens() external view returns (address[] memory) {
        return registeredTokens;
    }

    /**
     * @dev Check if mapping exists and is active
     */
    function isMappingActive(
        address syntheticToken,
        uint32 chainId
    ) external view returns (bool) {
        TokenMapping memory tokenMapping= mappings[syntheticToken][chainId];
        return tokenMapping.sourceToken != address(0) && tokenMapping.isActive;
    }

    /**
     * @dev Calculate conversion rate between source and synthetic decimals
     */
    function getConversionRate(
        address syntheticToken,
        uint32 chainId
    ) external view returns (uint256 rate, uint8 sourceDecimals, uint8 syntheticDecimals) {
        TokenMapping memory tokenMapping = mappings[syntheticToken][chainId];
        if (tokenMapping.sourceToken == address(0)) {
            revert TokenMappingNotExists(syntheticToken, chainId);
        }
        if (!tokenMapping.isActive) {
            revert MappingNotActive(syntheticToken, chainId);
        }

        sourceDecimals = tokenMapping.sourceDecimals;
        syntheticDecimals = tokenMapping.syntheticDecimals;
        
        if (sourceDecimals > syntheticDecimals) {
            rate = 10 ** (sourceDecimals - syntheticDecimals);
        } else {
            rate = 1; // 1:1 ratio or pad with zeros
        }
    }

    /**
     * @dev Convert amount from source decimals to synthetic decimals
     */
    function convertToSyntheticAmount(
        address syntheticToken,
        uint32 sourceChainId,
        uint256 sourceAmount
    ) external view returns (uint256 syntheticAmount) {
        (uint256 rate, uint8 sourceDecimals, uint8 syntheticDecimals) = 
            this.getConversionRate(syntheticToken, sourceChainId);
            
        if (sourceDecimals > syntheticDecimals) {
            // Truncate: divide by rate
            syntheticAmount = sourceAmount / rate;
        } else if (sourceDecimals < syntheticDecimals) {
            // Pad: multiply by rate  
            syntheticAmount = sourceAmount * (10 ** (syntheticDecimals - sourceDecimals));
        } else {
            // Same decimals: 1:1
            syntheticAmount = sourceAmount;
        }
    }

    /**
     * @dev Convert amount from synthetic decimals to source decimals
     */
    function convertToSourceAmount(
        address syntheticToken,
        uint32 targetChainId,
        uint256 syntheticAmount
    ) external view returns (uint256 sourceAmount) {
        (uint256 rate, uint8 sourceDecimals, uint8 syntheticDecimals) = 
            this.getConversionRate(syntheticToken, targetChainId);
            
        if (sourceDecimals > syntheticDecimals) {
            // Restore: multiply by rate
            sourceAmount = syntheticAmount * rate;
        } else if (sourceDecimals < syntheticDecimals) {
            // Truncate: divide by rate
            sourceAmount = syntheticAmount / (10 ** (syntheticDecimals - sourceDecimals));
        } else {
            // Same decimals: 1:1
            sourceAmount = syntheticAmount;
        }
    }
}