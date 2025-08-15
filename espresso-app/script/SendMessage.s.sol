// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {Counter} from "../src/Counter.sol";

contract SendMessage is Script {
    function run() public {
        vm.startBroadcast();

        address counterAddress = vm.envAddress("CONTRACT_RARI");
        Counter counter = Counter(counterAddress);

        // Example destination address - update with actual deployed address
        address appDestinationAddress = vm.envOr("CONTRACT_APPCHAIN", address(0x123));
        address sender = msg.sender;
        address recipient = msg.sender; // Example recipient
        address inputTokenAddress = 0xA0B86a33E6db3DC86d6e9B7a4c7fd8e8C3f7d1b5; // Example token
        address outputTokenAddress = 0xb1c56a44E7dc3fe96D7e8C8A5C8Fe9F9D4F8E2c6; // Example token
        uint256 amount = 100_000;

        bytes32 messageId = counter.sendMessage(
            appDestinationAddress, sender, recipient, inputTokenAddress, outputTokenAddress, amount
        );

        console.log("Message sent with ID:");
        console.logBytes32(messageId);

        vm.stopBroadcast();
    }
}
