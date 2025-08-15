// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockERC20 is ERC20 {
    uint8 private _decimals;

    constructor(string memory name, string memory symbol, uint8 decimals_) ERC20(name, symbol) {
        _decimals = decimals_;
    }

    function decimals() public view virtual override returns (uint8) {
        return _decimals;
    }

    function mint(address to, uint256 amount) external {
        _mint(to, amount);
    }

    function mintToSelf(
        uint256 amount
    ) external {
        _mint(msg.sender, amount);
    }

    function faucet() external {
        // Standard faucet amounts based on token type
        if (_decimals == 8) {
            // WBTC: 0.1 BTC
            _mint(msg.sender, 10_000_000); // 0.1 * 10^8
        } else if (_decimals == 18) {
            // WETH: 1 ETH
            _mint(msg.sender, 1 ether);
        } else if (_decimals == 6) {
            // USDT: 1000 USDT
            _mint(msg.sender, 1000 * 10 ** 6);
        } else {
            // Default: mint 1000 tokens with proper decimals
            _mint(msg.sender, 1000 * 10 ** _decimals);
        }
    }
}
