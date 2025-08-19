// Deployed contract addresses for cross-chain synthetic token system
// This file will be updated after each deployment with actual addresses

export interface ContractAddresses {
  [contractName: string]: string;
}

export interface DeployedContracts {
  [chainId: number]: ContractAddresses;
}

export const deployedContracts: DeployedContracts = {
  // Rari Testnet (Host Chain) - Chain ID: 1918988905
  1918988905: {
    // Core trading contracts (UPDATED - Fixed struct encoding)
    BalanceManager: "0xDf997311A013F15Df5264172f3a448B14917CFE8",
    TokenRegistry: "0x13013075DFc0793f2C6E258d9a3c40881E6DA43F",
    SyntheticTokenFactory: "0xe14c4c8c13655Cdd6A537054c06423Bf64655B51",
    
    // Synthetic tokens (NEW - Fixed encoding)
    gsUSDT: "0x8bA339dDCC0c7140dC6C2E268ee37bB308cd4C68",
    gsWETH: "0xC7A1777e80982E01e07406e6C6E8B30F5968F836",
    gsWBTC: "0x996BB75Aa83EAF0Ee2916F3fb372D16520A99eEF",
    
    // Helper contracts
    HelperTestnet: "0xdaE97900D4B184c5D2012dcdB658c008966466DD"
  },

  // Arbitrum Sepolia - Chain ID: 421614
  421614: {
    // Vault contracts
    ChainBalanceManager: "0x3045d3F470DC234909fe385c6432C33B1Bf83142",
    
    // Mock source tokens
    USDT: "0x5eafC52D170ff391D41FBA99A7e91b9c4D49929a",
    WETH: "0x6B4C6C7521B3Ed61a9fA02E926b73D278B2a6ca7",
    WBTC: "0x24E55f604FF98a03B9493B53bA3ddEbD7d02733A"
  },

  // Rise Sepolia - Chain ID: 11155931
  11155931: {
    // Vault contracts
    ChainBalanceManager: "0xdd7bFBE108A6D22a0f809391291462EafCd9DC98",
    
    // Mock source tokens
    USDT: "0x7A82c3054ACD15135BD41e054f0A45124Ef75b79",
    WETH: "0x069387692E78638FaB64a485907eB8923e49685D",
    WBTC: "0x78910F83C294a6056ACe2066F33136Fb97aC0f43"
  },

  // Appchain Testnet - Chain ID: 4661
  4661: {
    // Vault contracts
    ChainBalanceManager: "0xDD239eD29C963B4acf8092bf43842208F9c2A51a",
    
    // Mock source tokens
    USDT: "0x1362Dd75d8F1579a0Ebd62DF92d8F3852C3a7516",
    WETH: "0x02950119C4CCD1993f7938A55B8Ab8384C3CcE4F",
    WBTC: "0xb2e9Eabb827b78e2aC66bE17327603778D117d18"
  }
};

// Helper functions to get contract addresses
export function getContractAddress(chainId: number, contractName: string): string {
  const chainContracts = deployedContracts[chainId];
  if (!chainContracts) {
    throw new Error(`No contracts deployed on chain ${chainId}`);
  }
  
  const address = chainContracts[contractName];
  if (!address) {
    throw new Error(`Contract ${contractName} not found on chain ${chainId}`);
  }
  
  return address;
}

export function setContractAddress(chainId: number, contractName: string, address: string): void {
  if (!deployedContracts[chainId]) {
    deployedContracts[chainId] = {};
  }
  deployedContracts[chainId][contractName] = address;
}

export function getAllContractsForChain(chainId: number): ContractAddresses {
  return deployedContracts[chainId] || {};
}

export function isContractDeployed(chainId: number, contractName: string): boolean {
  const chainContracts = deployedContracts[chainId];
  return !!(chainContracts && chainContracts[contractName]);
}

// Export chain IDs for convenience
export const CHAIN_IDS = {
  RARI_TESTNET: 1918988905,
  ARBITRUM_SEPOLIA: 421614,
  RISE_SEPOLIA: 11155931,
  APPCHAIN_TESTNET: 4661
} as const;

// Export contract names for type safety
export const CONTRACT_NAMES = {
  // Host chain (Rari)
  BALANCE_MANAGER: "BalanceManager",
  TOKEN_REGISTRY: "TokenRegistry", 
  SYNTHETIC_TOKEN_FACTORY: "SyntheticTokenFactory",
  HELPER_TESTNET: "HelperTestnet",
  
  // Synthetic tokens
  GS_USDT: "gsUSDT",
  GS_WETH: "gsWETH", 
  GS_WBTC: "gsWBTC",
  
  // Source chains
  CHAIN_BALANCE_MANAGER: "ChainBalanceManager",
  USDT: "USDT",
  WETH: "WETH",
  WBTC: "WBTC"
} as const;