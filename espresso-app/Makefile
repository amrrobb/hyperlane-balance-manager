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

# Display help information
help:
	@echo "Makefile targets:"
	@echo "  deploy-rari          - Deploy Counter contract to Rari testnet"
	@echo "  deploy-appchain      - Deploy Counter contract to Appchain testnet"
	@echo "  deploy               - Deploy Counter contract to specified network (e.g., make deploy network=rari_testnet)"
	@echo "  deploy-rari-verify   - Deploy and verify Counter contract to Rari testnet"
	@echo "  deploy-appchain-verify - Deploy and verify Counter contract to Appchain testnet"
	@echo "  deploy-verify        - Deploy and verify Counter contract to specified network"
	@echo "  send-message         - Send a test message from Rari to Appchain (requires CONTRACT_RARI env var)"
	@echo "  compile              - Compile the contracts"
	@echo "  test                 - Run all tests"
	@echo "  fork                 - Run forked tests"
	@echo "  lint                 - Lint the code"
	@echo "  format               - Format the code"
	@echo "  chain                - Start local anvil chain"
	@echo "  help                 - Display this help information"

.PHONY: compile test fork lint format deploy deploy-rari deploy-appchain deploy-verify deploy-rari-verify deploy-appchain-verify send-message help check-env chain