#!/usr/bin/env node

/**
 * Script to update deployed-contracts.ts with actual deployment addresses
 * 
 * Usage:
 * node script/UpdateDeployedContracts.js --chain 1918988905 --contract BalanceManager --address 0x123...
 * node script/UpdateDeployedContracts.js --chain 421614 --contract ChainBalanceManager --address 0x456...
 */

const fs = require('fs');
const path = require('path');

// Parse command line arguments
const args = process.argv.slice(2);
const chainIdIndex = args.indexOf('--chain');
const contractIndex = args.indexOf('--contract');
const addressIndex = args.indexOf('--address');

if (chainIdIndex === -1 || contractIndex === -1 || addressIndex === -1) {
    console.error('Usage: node UpdateDeployedContracts.js --chain <chainId> --contract <contractName> --address <address>');
    process.exit(1);
}

const chainId = args[chainIdIndex + 1];
const contractName = args[contractIndex + 1];
const address = args[addressIndex + 1];

// Validate inputs
if (!chainId || !contractName || !address) {
    console.error('Missing required arguments');
    process.exit(1);
}

// Path to deployed-contracts.ts
const contractsFilePath = path.join(__dirname, '../deployed-contracts.ts');

try {
    // Read the file
    let content = fs.readFileSync(contractsFilePath, 'utf8');
    
    // Find the chain section and update the specific contract
    const chainPattern = new RegExp(`(${chainId}:\\s*{[^}]*${contractName}:\\s*)"[^"]*"`, 'g');
    const replacement = `$1"${address}"`;
    
    if (content.match(chainPattern)) {
        content = content.replace(chainPattern, replacement);
        
        // Write back to file
        fs.writeFileSync(contractsFilePath, content, 'utf8');
        
        console.log(`✅ Updated ${contractName} on chain ${chainId} to ${address}`);
    } else {
        console.error(`❌ Could not find contract ${contractName} on chain ${chainId}`);
        process.exit(1);
    }
    
} catch (error) {
    console.error('Error updating deployed-contracts.ts:', error.message);
    process.exit(1);
}