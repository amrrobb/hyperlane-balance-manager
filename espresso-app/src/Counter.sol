// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import "../lib/hyperlane-monorepo/solidity/contracts/interfaces/IMailbox.sol";
import "../lib/hyperlane-monorepo/solidity/contracts/interfaces/IMessageRecipient.sol";
import {OrderData, OrderEncoder} from "./lib/OrderEncoder.sol";

contract Counter {
    uint256 public number;

    event ReceivedMessage(uint32 origin, bytes32 sender, bytes message);

    // Rari testnet mailbox address
    address constant mailboxAddress = 0xb0bb23B185A7Ba519426C038DEcAFaB4D0a9055b;
    // Appchain testnet mailbox address
    address constant mailboxAddressDestination = 0x4C58973d0Eb3CeB8aBfd933A1C6EE6f8EA178064;

    // --------------- SOURCE: Logic for sending message ---------------
    function sendMessage(
        address appDestinationAddress,
        address sender,
        address recipient,
        address inputTokenAddress,
        address outputTokenAddress,
        uint256 amount
    ) public returns (bytes32) {
        // Appchain ID
        uint32 originDomain = uint32(block.chainid);
        uint32 destinationDomain = 4661;

        IMailbox mailbox = IMailbox(mailboxAddress);
        bytes32 appDestinationAddressBytes32 = addressToBytes32(appDestinationAddress);

        // Create order data
        OrderData memory order = OrderData(
            OrderEncoder.addressToBytes32(sender),
            OrderEncoder.addressToBytes32(recipient),
            OrderEncoder.addressToBytes32(inputTokenAddress),
            OrderEncoder.addressToBytes32(outputTokenAddress),
            amount,
            originDomain,
            destinationDomain
        );

        bytes memory encodedData = OrderEncoder.encode(order);
        bytes32 messageId =
            mailbox.dispatch(destinationDomain, appDestinationAddressBytes32, encodedData);

        return messageId;
    }

    function addressToBytes32(
        address _addr
    ) internal pure returns (bytes32) {
        return bytes32(uint256(uint160(_addr)));
    }

    // --------------- DESTINATION: Logic for receiving a message ----------------------
    modifier onlyMailbox() {
        require(msg.sender == mailboxAddressDestination);
        _;
    }

    function handle(uint32 _origin, bytes32 _sender, bytes calldata _body) external onlyMailbox {
        // Decode the order data
        OrderData memory order = OrderEncoder.decode(_body);

        // Just increment the local counter when receiving the message
        number = order.amount;

        // Emit the event
        emit ReceivedMessage(_origin, _sender, _body);

        // You can now access all the decoded fields:
        // order.sender, order.recipient, order.inputTokenAddress, etc.
    }
}
