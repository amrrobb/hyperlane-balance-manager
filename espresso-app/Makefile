# Load environment variables from .env file
include .env
export

# Default network if not specified
network ?= rari_testnet

# Ensure required environment variables are set
check-env:
	@if [ -z "$(PRIVATE_KEY)" ]; then \
		echo "Error: PRIVATE_KEY is not set in .env"; \
		exit 1; \
	fi

# Compile contracts
compile:
	forge compile

# Run tests
test:
	forge test

# Run forked tests
fork:
	forge test --fork-url $(network)

# Run cross-chain fork tests
test-fork: check-env
	@echo "Running cross-chain fork tests..."
	forge test --match-contract ForkTest -vv

# Cross-chain interaction demos
demo-deposit: check-env
	@echo "=== Running Cross-Chain Deposit Demo on Arbitrum ==="
	forge script script/cross-chain/CrossChainDemo.s.sol:CrossChainDemo --sig "runDeposit()" \
		--rpc-url arbitrum_sepolia \
		--broadcast --private-key $(PRIVATE_KEY)

demo-withdraw: check-env
	@echo "=== Running Cross-Chain Withdraw Demo on Rari ==="
	forge script script/cross-chain/CrossChainDemo.s.sol:CrossChainDemo --sig "runWithdraw()" \
		--rpc-url rari_testnet \
		--broadcast --private-key $(PRIVATE_KEY)

demo-verify: check-env
	@echo "=== Verifying Unlock Status on Arbitrum ==="
	forge script script/cross-chain/CrossChainDemo.s.sol:CrossChainDemo --sig "runVerifyUnlock()" \
		--rpc-url arbitrum_sepolia \
		--private-key $(PRIVATE_KEY)

# Individual cross-chain scripts
deposit-arbitrum: check-env
	@echo "Depositing tokens on Arbitrum..."
	forge script script/cross-chain/DepositAndMint.s.sol \
		--rpc-url arbitrum_sepolia \
		--broadcast --private-key $(PRIVATE_KEY)

withdraw-rari: check-env
	@echo "Withdrawing tokens from Rari..."
	forge script script/cross-chain/WithdrawAndUnlock.s.sol \
		--rpc-url rari_testnet \
		--broadcast --private-key $(PRIVATE_KEY)

verify-balance-rari: check-env
	@echo "Checking synthetic token balances on Rari..."
	forge script script/cross-chain/VerifyBalance.s.sol \
		--rpc-url rari_testnet

verify-unlock-arbitrum: check-env
	@echo "Checking unlocked token status on Arbitrum..."
	forge script script/cross-chain/VerifyWithdraw.s.sol \
		--rpc-url arbitrum_sepolia

# Complete demo flow with instructions
demo-complete: check-env
	@echo "=========================================="
	@echo "GTX Cross-Chain Demo - Complete Flow"
	@echo "=========================================="
	@echo ""
	@echo "This demo will guide you through:"
	@echo "1. Depositing USDT on Arbitrum"
	@echo "2. Minting gsUSDT on Rari"
	@echo "3. Withdrawing gsUSDT from Rari" 
	@echo "4. Unlocking USDT on Arbitrum"
	@echo ""
	@echo "Step 1: Run 'make demo-deposit'"
	@echo "Step 2: Wait 2-5 minutes for message delivery"
	@echo "Step 3: Run 'make demo-withdraw'"
	@echo "Step 4: Wait 2-5 minutes for message delivery"  
	@echo "Step 5: Run 'make demo-verify'"
	@echo ""
	@echo "Ready to start? Run: make demo-deposit"

# Token whitelisting setup
setup-rari: check-env
	@echo "Setting up Rari (Host Chain)..."
	forge script script/setup/WhitelistTokens.s.sol --sig "setupRari()" \
		--rpc-url rari_testnet \
		--broadcast --private-key $(PRIVATE_KEY)

setup-arbitrum: check-env
	@echo "Setting up Arbitrum (Source Chain)..."
	forge script script/setup/WhitelistTokens.s.sol --sig "setupArbitrum()" \
		--rpc-url arbitrum_sepolia \
		--broadcast --private-key $(PRIVATE_KEY)

setup-rise: check-env
	@echo "Setting up Rise (Source Chain)..."
	forge script script/setup/WhitelistTokens.s.sol --sig "setupRise()" \
		--rpc-url rise_sepolia \
		--broadcast --private-key $(PRIVATE_KEY)

setup-appchain: check-env
	@echo "Setting up Appchain (Source Chain)..."
	forge script script/setup/WhitelistTokens.s.sol --sig "setupAppchain()" \
		--rpc-url appchain_testnet \
		--broadcast --private-key $(PRIVATE_KEY)

# Complete setup instructions
setup-all-chains: check-env
	@echo "=========================================="
	@echo "GTX Token Whitelisting Setup"
	@echo "=========================================="
	@echo ""
	@echo "Run these commands in order:"
	@echo ""
	@echo "1. make setup-rari      # Setup host chain (Rari)"
	@echo "2. make setup-arbitrum  # Setup Arbitrum source chain"
	@echo "3. make setup-rise      # Setup Rise source chain"
	@echo "4. make setup-appchain  # Setup Appchain source chain"
	@echo ""
	@echo "This will whitelist USDT, WETH, and WBTC on all chains"
	@echo "and configure cross-chain token mappings."
	@echo ""
	@echo "Ready to start? Run: make setup-rari"

# Check setup status
check-setup: check-env
	@echo "Checking setup status across all chains..."
	@echo "Rari synthetic tokens:"
	forge script script/cross-chain/VerifyBalance.s.sol --rpc-url rari_testnet
	@echo ""
	@echo "Arbitrum whitelisted tokens:"
	forge script script/cross-chain/VerifyWithdraw.s.sol --rpc-url arbitrum_sepolia

# Lint the code
lint:
	forge fmt --check

# Format the code
format:
	forge fmt

# Start local anvil chain
chain:
	anvil --chain-id 31337

# Deploy Counter contract to Rari testnet
deploy-rari: check-env
	forge script script/Deploy.s.sol:Deploy --rpc-url rari_testnet --private-key $(PRIVATE_KEY) --broadcast

# Deploy Counter contract to Appchain testnet
deploy-appchain: check-env
	forge script script/Deploy.s.sol:Deploy --rpc-url appchain_testnet --private-key $(PRIVATE_KEY) --broadcast

# Deploy Counter contract to specified network
deploy: check-env
	forge script script/Deploy.s.sol:Deploy --rpc-url $(network) --private-key $(PRIVATE_KEY) --broadcast

# Deploy and verify Counter contract to Rari testnet
deploy-rari-verify: check-env
	forge script script/Deploy.s.sol:Deploy --rpc-url rari_testnet --private-key $(PRIVATE_KEY) --broadcast --verify

# Deploy and verify Counter contract to Appchain testnet
deploy-appchain-verify: check-env
	forge script script/Deploy.s.sol:Deploy --rpc-url appchain_testnet --private-key $(PRIVATE_KEY) --broadcast --verify

# Deploy and verify Counter contract to specified network
deploy-verify: check-env
	forge script script/Deploy.s.sol:Deploy --rpc-url $(network) --private-key $(PRIVATE_KEY) --broadcast --verify

# Send a test message from Rari to Appchain
send-message: check-env
	@if [ -z "$(CONTRACT_RARI)" ]; then \
		echo "Error: CONTRACT_RARI is not set"; \
		exit 1; \
	fi
	forge script script/SendMessage.s.sol:SendMessage --rpc-url rari_testnet --private-key $(PRIVATE_KEY) --broadcast

# ===== GTX DEPLOYMENT COMMANDS =====

# Deploy all GTX contracts (Host chain first, then source chains)
deploy-gtx-all: check-env
	@echo "Deploying complete GTX architecture..."
	make deploy-gtx-rari
	make deploy-gtx-arbitrum
	make deploy-gtx-rise
	make deploy-gtx-appchain

# Deploy GTX Host chain contracts on Rari
deploy-gtx-rari: check-env
	@echo "Deploying GTX Host chain contracts on Rari..."
	forge script script/DeployRari.s.sol:DeployRari --rpc-url rari_testnet --private-key $(PRIVATE_KEY) --broadcast

# Deploy GTX source chain contracts on Arbitrum Sepolia
deploy-gtx-arbitrum: check-env
	@echo "Deploying GTX source chain contracts on Arbitrum Sepolia..."
	CHAIN_ID=421614 forge script script/DeploySourceChain.s.sol:DeploySourceChain --rpc-url arbitrum_sepolia --private-key $(PRIVATE_KEY) --broadcast

# Deploy GTX source chain contracts on Rise Sepolia
deploy-gtx-rise: check-env
	@echo "Deploying GTX source chain contracts on Rise Sepolia..."
	CHAIN_ID=11155931 forge script script/DeploySourceChain.s.sol:DeploySourceChain --rpc-url rise_sepolia --private-key $(PRIVATE_KEY) --broadcast

# Deploy GTX source chain contracts on Appchain Testnet
deploy-gtx-appchain: check-env
	@echo "Deploying GTX source chain contracts on Appchain Testnet..."
	CHAIN_ID=4661 forge script script/DeploySourceChain.s.sol:DeploySourceChain --rpc-url appchain_testnet --private-key $(PRIVATE_KEY) --broadcast

# Test GTX cross-chain functionality
test-gtx: check-env
	@echo "Testing GTX cross-chain functionality..."
	@echo "Note: Make sure to run this after deploying all contracts and updating addresses"
	forge test --match-path "test/integration/*" --fork-url rari_testnet

# Update deployed contract address in TypeScript file
update-address:
	@if [ -z "$(CHAIN)" ] || [ -z "$(CONTRACT)" ] || [ -z "$(ADDRESS)" ]; then \
		echo "Usage: make update-address CHAIN=1918988905 CONTRACT=BalanceManager ADDRESS=0x123..."; \
		exit 1; \
	fi
	node script/UpdateDeployedContracts.js --chain $(CHAIN) --contract $(CONTRACT) --address $(ADDRESS)

# Configure ChainBalanceManager with destination BalanceManager address
configure-chain-balance-manager: check-env
	@if [ -z "$(CHAIN_BALANCE_MANAGER)" ] || [ -z "$(DESTINATION_BALANCE_MANAGER)" ] || [ -z "$(DESTINATION_DOMAIN)" ] || [ -z "$(NETWORK)" ]; then \
		echo "Usage: make configure-chain-balance-manager CHAIN_BALANCE_MANAGER=0x123... DESTINATION_BALANCE_MANAGER=0x456... DESTINATION_DOMAIN=1918988905 NETWORK=arbitrum_sepolia"; \
		exit 1; \
	fi
	CHAIN_BALANCE_MANAGER=$(CHAIN_BALANCE_MANAGER) DESTINATION_BALANCE_MANAGER=$(DESTINATION_BALANCE_MANAGER) DESTINATION_DOMAIN=$(DESTINATION_DOMAIN) \
	forge script script/ConfigureChainBalanceManager.s.sol:ConfigureChainBalanceManager \
	--rpc-url $(NETWORK) --private-key $(PRIVATE_KEY) --broadcast

# Complete cross-chain configuration with token mappings
configure-cross-chain: check-env
	@if [ -z "$(CHAIN_BALANCE_MANAGER)" ] || [ -z "$(DESTINATION_BALANCE_MANAGER)" ] || [ -z "$(TOKEN_REGISTRY)" ] || [ -z "$(NETWORK)" ]; then \
		echo "Usage: make configure-cross-chain with all required environment variables"; \
		echo "Required: CHAIN_BALANCE_MANAGER, DESTINATION_BALANCE_MANAGER, TOKEN_REGISTRY"; \
		echo "Required: USDT_ADDR, WETH_ADDR, WBTC_ADDR, GS_USDT_ADDR, GS_WETH_ADDR, GS_WBTC_ADDR"; \
		echo "Required: DESTINATION_DOMAIN, NETWORK"; \
		exit 1; \
	fi
	forge script script/ConfigureCrossChain.s.sol:ConfigureCrossChain \
	--rpc-url $(NETWORK) --private-key $(PRIVATE_KEY) --broadcast

# Deploy mock tokens to all testnets
deploy-mock-tokens-all: check-env
	@echo "Deploying mock tokens to all testnets..."
	make deploy-mock-tokens-rari
	make deploy-mock-tokens-appchain
	make deploy-mock-tokens-arbitrum
	make deploy-mock-tokens-rise

# Deploy mock tokens to Rari testnet
deploy-mock-tokens-rari: check-env
	forge script script/DeployMockTokens.s.sol:DeployMockTokensScript --rpc-url rari_testnet --private-key $(PRIVATE_KEY) --broadcast

# Deploy mock tokens to Appchain testnet
deploy-mock-tokens-appchain: check-env
	forge script script/DeployMockTokens.s.sol:DeployMockTokensScript --rpc-url appchain_testnet --private-key $(PRIVATE_KEY) --broadcast

# Deploy mock tokens to Arbitrum Sepolia
deploy-mock-tokens-arbitrum: check-env
	forge script script/DeployMockTokens.s.sol:DeployMockTokensScript --rpc-url arbitrum_sepolia --private-key $(PRIVATE_KEY) --broadcast

# Deploy mock tokens to Rise Sepolia
deploy-mock-tokens-rise: check-env
	forge script script/DeployMockTokens.s.sol:DeployMockTokensScript --rpc-url rise_sepolia --private-key $(PRIVATE_KEY) --broadcast

# Mint mock tokens on specified network (requires token addresses in .env)
mint-tokens: check-env
	forge script script/MintMockTokens.s.sol:MintMockTokensScript --rpc-url $(network) --private-key $(PRIVATE_KEY) --broadcast

# Mint mock tokens on Rari testnet
mint-tokens-rari: check-env
	forge script script/MintMockTokens.s.sol:MintMockTokensScript --rpc-url rari_testnet --private-key $(PRIVATE_KEY) --broadcast

# Mint mock tokens on Appchain testnet
mint-tokens-appchain: check-env
	forge script script/MintMockTokens.s.sol:MintMockTokensScript --rpc-url appchain_testnet --private-key $(PRIVATE_KEY) --broadcast

# Use faucet for all tokens on specified network
faucet-tokens: check-env
	forge script script/MintMockTokens.s.sol:MintMockTokensScript --sig "faucet()" --rpc-url $(network) --private-key $(PRIVATE_KEY) --broadcast

# Configure new BalanceManager with all source chains and update ChainBalanceManagers
configure-new-balancemanager: check-env
	@echo "Configuring new BalanceManager with all source chains..."
	forge script script/setup/SetupNewBalanceManager.s.sol:SetupNewBalanceManager --broadcast


# Update only ChainBalanceManagers to point to new BalanceManager
update-chain-balance-managers: check-env
	@echo "Updating ChainBalanceManagers to point to new BalanceManager..."
	forge script script/setup/UpdateChainBalanceManagers.s.sol:UpdateChainBalanceManagers --broadcast

# Complete contract configuration after deployment
configure-contracts: check-env
	@echo "Configuring all contracts with mappings, tokens, and cross-chain setup..."
	forge script script/setup/ConfigureContracts.s.sol:ConfigureContracts --broadcast

# Setup TokenRegistry with synthetic tokens and mappings
setup-token-registry: check-env
	@echo "Setting up TokenRegistry with synthetic tokens and cross-chain mappings..."
	forge script script/setup/SetupTokenRegistry.s.sol:SetupTokenRegistry --broadcast

# Update ChainBalanceManager token mappings (quick fix)
update-mappings: check-env
	@echo "Updating ChainBalanceManager token mappings with correct gsToken addresses..."
	forge script script/setup/UpdateTokenMappings.s.sol:UpdateTokenMappings --broadcast

# Display help information
help:
	@echo "=== GTX Cross-Chain Synthetic Token System ==="
	@echo ""
	@echo "GTX Deployment Commands:"
	@echo "  deploy-gtx-all       - Deploy complete GTX architecture to all chains"
	@echo "  deploy-gtx-rari      - Deploy Host chain contracts (BalanceManager, TokenRegistry, etc.)"
	@echo "  deploy-gtx-arbitrum  - Deploy source chain contracts on Arbitrum Sepolia"
	@echo "  deploy-gtx-rise      - Deploy source chain contracts on Rise Sepolia"
	@echo "  deploy-gtx-appchain  - Deploy source chain contracts on Appchain Testnet"
	@echo "  test-gtx             - Run GTX integration tests"
	@echo "  update-address       - Update deployed contract address (CHAIN=id CONTRACT=name ADDRESS=addr)"
	@echo ""
	@echo "GTX Configuration Commands:"
	@echo "  configure-new-balancemanager  - Configure new BalanceManager with all source chains"
	@echo "  update-chain-balance-managers - Update only ChainBalanceManagers (minimal)"
	@echo "  configure-contracts           - Complete setup: tokens, mappings, cross-chain config"
	@echo ""
	@echo "Legacy Commands:"
	@echo "  deploy-rari          - Deploy Counter contract to Rari testnet"
	@echo "  deploy-appchain      - Deploy Counter contract to Appchain testnet"
	@echo "  deploy               - Deploy Counter contract to specified network"
	@echo "  send-message         - Send a test message from Rari to Appchain"
	@echo ""
	@echo "Development Commands:"
	@echo "  compile              - Compile the contracts"
	@echo "  test                 - Run all tests"
	@echo "  fork                 - Run forked tests"
	@echo "  lint                 - Lint the code"
	@echo "  format               - Format the code"
	@echo "  chain                - Start local anvil chain"
	@echo "  help                 - Display this help information"

.PHONY: compile test fork lint format deploy deploy-rari deploy-appchain deploy-verify deploy-rari-verify deploy-appchain-verify send-message help check-env chain