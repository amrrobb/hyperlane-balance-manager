const { ethers } = require('ethers');

// The hex message to decode
const hexMessage = "0x0000000000000000000000000000000000000000000000000000000000000020000000000000000000000000dc24d265fd29597d29a2bc6311614b1e06a1268700000000000000000000000077c037fbf42e85db1487b390b08f58c00f43881200000000000000000000000000000000000000000000000000000000017d78400000000000000000000000000000000000000000000000000000000000001235000000000000000000000000000000000000000000000000000000000000000500000000000000000000000000000000000000";

// Define the DepositMessage struct ABI
const depositMessageABI = [
    "tuple(uint8 messageType, address syntheticToken, address user, uint256 amount, uint32 sourceChainId, uint256 nonce)"
];

// Decode the message
try {
    console.log("=== Decoding Hyperlane Message ===\n");
    console.log("Original hex:", hexMessage);
    console.log("Length:", hexMessage.length, "characters\n");
    
    // The first 32 bytes (64 hex chars) are the offset pointer to the actual data
    // Skip the "0x" and the first 64 characters (32 bytes offset)
    const actualData = "0x" + hexMessage.slice(66);
    console.log("Data after offset:", actualData);
    console.log("Data length:", actualData.length, "characters\n");
    
    // Decode the DepositMessage struct
    const decoded = ethers.AbiCoder.defaultAbiCoder().decode(depositMessageABI, hexMessage);
    const message = decoded[0];
    
    console.log("=== Decoded DepositMessage ===");
    console.log("messageType:", message.messageType.toString());
    console.log("syntheticToken:", message.syntheticToken);
    console.log("user:", message.user);
    console.log("amount:", ethers.formatUnits(message.amount, 6), "USDT"); // USDT has 6 decimals
    console.log("amount (raw):", message.amount.toString());
    console.log("sourceChainId:", message.sourceChainId.toString());
    console.log("nonce:", message.nonce.toString());
    
    // Check if this matches expected values
    console.log("\n=== Validation ===");
    console.log("Message Type Check:");
    console.log("  Expected DEPOSIT_MESSAGE = 2");
    console.log("  Actual:", message.messageType.toString());
    console.log("  Valid:", message.messageType.toString() === "2" ? "✓" : "✗");
    
    console.log("\nSynthetic Token Check:");
    console.log("  Expected gsUSDT: 0xdc24D265fd29597d29A2bC6311614B1e06a12687");
    console.log("  Actual:", message.syntheticToken);
    console.log("  Valid:", message.syntheticToken.toLowerCase() === "0xdc24d265fd29597d29a2bc6311614b1e06a12687" ? "✓" : "✗");
    
    console.log("\nAmount Check:");
    console.log("  Raw amount:", message.amount.toString());
    console.log("  Formatted (6 decimals):", ethers.formatUnits(message.amount, 6), "tokens");
    console.log("  Valid (> 0):", message.amount > 0 ? "✓" : "✗");
    
    console.log("\nSource Chain ID Check:");
    console.log("  Value:", message.sourceChainId.toString());
    console.log("  Likely Espresso Testnet Domain ID:", message.sourceChainId.toString());
    
} catch (error) {
    console.error("Error decoding message:", error);
    
    // Try to decode as raw bytes to see the structure
    console.log("\n=== Raw Byte Analysis ===");
    const bytes = hexMessage.slice(2); // Remove 0x
    
    // Parse chunks of 64 characters (32 bytes each)
    for (let i = 0; i < bytes.length; i += 64) {
        const chunk = bytes.slice(i, i + 64);
        const offset = i / 2;
        console.log(`Bytes ${offset}-${offset + 31}: 0x${chunk}`);
        
        // Try to interpret as different types
        if (chunk.length === 64) {
            try {
                const asUint256 = ethers.toBigInt("0x" + chunk);
                const asAddress = "0x" + chunk.slice(24); // Last 20 bytes
                console.log(`  As uint256: ${asUint256.toString()}`);
                console.log(`  As address: ${asAddress}`);
            } catch (e) {
                console.log(`  Could not parse as number`);
            }
        }
        console.log("");
    }
}