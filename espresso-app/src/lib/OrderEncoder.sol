// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

struct OrderData {
    bytes32 sender;
    bytes32 recipient;
    bytes32 inputTokenAddress;
    bytes32 outputTokenAddress;
    uint256 amount;
    uint32 originDomain;
    uint32 destinationDomain;
}

library OrderEncoder {
    function encode(
        OrderData memory order
    ) internal pure returns (bytes memory) {
        return abi.encode(
            order.sender,
            order.recipient,
            order.inputTokenAddress,
            order.outputTokenAddress,
            order.amount,
            order.originDomain,
            order.destinationDomain
        );
    }

    function decode(
        bytes calldata data
    ) internal pure returns (OrderData memory) {
        (
            bytes32 sender,
            bytes32 recipient,
            bytes32 inputTokenAddress,
            bytes32 outputTokenAddress,
            uint256 amount,
            uint32 originDomain,
            uint32 destinationDomain
        ) = abi.decode(data, (bytes32, bytes32, bytes32, bytes32, uint256, uint32, uint32));

        return OrderData(
            sender,
            recipient,
            inputTokenAddress,
            outputTokenAddress,
            amount,
            originDomain,
            destinationDomain
        );
    }

    function addressToBytes32(
        address _addr
    ) internal pure returns (bytes32) {
        return bytes32(uint256(uint160(_addr)));
    }

    function bytes32ToAddress(
        bytes32 _bytes32
    ) internal pure returns (address) {
        return address(uint160(uint256(_bytes32)));
    }

    function id(
        OrderData memory order
    ) internal pure returns (bytes32) {
        return keccak256(encode(order));
    }
}
