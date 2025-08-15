// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

contract HelperTestnet is Ownable {
    // Custom errors
    error ChainAlreadyExists(uint256 chainId);
    error ChainNotExists(uint256 chainId);

    // Minimal on-chain data - only what's needed for execution
    struct ChainInfo {
        address mailbox; // 20 bytes
        uint32 domainId; // 4 bytes
    }

    mapping(uint256 => ChainInfo) public chains;

    // Optional: Pack active status separately if needed
    mapping(uint256 => bool) public isChainActive;

    uint256[] public supportedChainIds;

    event ChainAdded(uint256 indexed chainId, address indexed mailbox, uint32 domainId);
    event ChainStatusToggled(uint256 indexed chainId, bool isActive);

    constructor() Ownable(msg.sender) {
        // Rari Testnet
        chains[1_918_988_905] = ChainInfo({
            mailbox: 0x393EE49dA6e6fB9Ab32dd21D05096071cc7d9358,
            domainId: 1_918_988_905
        });
        isChainActive[1_918_988_905] = true;
        supportedChainIds.push(1_918_988_905);

        // Appchain Testnet
        chains[4661] =
            ChainInfo({mailbox: 0xc8d6B960CFe734452f2468A2E0a654C5C25Bb6b1, domainId: 4661});
        isChainActive[4661] = true;
        supportedChainIds.push(4661);

        // Arbitrum Sepolia
        chains[421_614] =
            ChainInfo({mailbox: 0x8DF6aDE95d25855ed0FB927ECD6a1D5Bb09d2145, domainId: 421_614});
        isChainActive[421_614] = true;
        supportedChainIds.push(421_614);

        // Base Sepolia
        chains[84_532] =
            ChainInfo({mailbox: 0x6811b65C31325D0abC0B59aD9be0D8ADd8299dCF, domainId: 84_532});
        isChainActive[84_532] = true;
        supportedChainIds.push(84_532);

        // Rise Sepolia
        chains[11_155_931] =
            ChainInfo({mailbox: 0xD377bFbea110cDbc3D31EaFB146AE6fA5b3190E3, domainId: 11_155_931});
        isChainActive[11_155_931] = true;
        supportedChainIds.push(11_155_931);

        // Optimism Sepolia
        chains[11_155_420] =
            ChainInfo({mailbox: 0xAECB3a3a5b32161c77a67Fe5E1Ed89dDF0FC0884, domainId: 11_155_420});
        isChainActive[11_155_420] = true;
        supportedChainIds.push(11_155_420);
    }

    function addChain(uint256 chainId, address mailbox, uint32 domainId) external {
        if (chains[chainId].mailbox != address(0)) revert ChainAlreadyExists(chainId);

        chains[chainId] = ChainInfo({mailbox: mailbox, domainId: domainId});

        isChainActive[chainId] = true;
        supportedChainIds.push(chainId);

        emit ChainAdded(chainId, mailbox, domainId);
    }

    function toggleChainStatus(
        uint256 chainId
    ) external {
        if (chains[chainId].mailbox == address(0)) revert ChainNotExists(chainId);
        isChainActive[chainId] = !isChainActive[chainId];

        emit ChainStatusToggled(chainId, isChainActive[chainId]);
    }

    function getChainInfo(
        uint256 chainId
    ) external view returns (ChainInfo memory) {
        return chains[chainId];
    }

    function getMailbox(
        uint256 chainId
    ) external view returns (address) {
        return chains[chainId].mailbox;
    }

    function getDomainId(
        uint256 chainId
    ) external view returns (uint32) {
        return chains[chainId].domainId;
    }

    function chainExists(
        uint256 chainId
    ) external view returns (bool) {
        return chains[chainId].mailbox != address(0);
    }

    function getSupportedChains() external view returns (uint256[] memory) {
        return supportedChainIds;
    }

    function getActiveChains() external view returns (uint256[] memory) {
        uint256 activeCount = 0;

        for (uint256 i = 0; i < supportedChainIds.length; i++) {
            if (isChainActive[supportedChainIds[i]]) {
                activeCount++;
            }
        }

        uint256[] memory activeChains = new uint256[](activeCount);
        uint256 index = 0;

        for (uint256 i = 0; i < supportedChainIds.length; i++) {
            if (isChainActive[supportedChainIds[i]]) {
                activeChains[index] = supportedChainIds[i];
                index++;
            }
        }

        return activeChains;
    }
}
