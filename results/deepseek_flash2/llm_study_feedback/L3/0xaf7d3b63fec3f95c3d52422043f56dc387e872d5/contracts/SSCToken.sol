// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "solana-library/spl_token.sol";

/// @title  SSCToken — Super System Chain ($SSC)
/// @notice Plain ERC-20, fixed supply 8B. No owner, no pause, no mint,
///         no signature surface. Fully decentralized.
contract SSCToken is SPLToken {

    uint256 public constant MAX_SUPPLY = 8_000_000_000 * 10**18;

    event TokensBurned(address indexed from, uint256 amount);

    constructor() SPLToken("Super System Chain", "SSC", 18) {
        _mint(MAX_SUPPLY);
    }

    /// @notice Burn caller's tokens — sent to address(0), totalSupply decreases.
    function burn(uint256 amount) external {
        _burn(amount);
        emit TokensBurned(msg.sender, amount);
    }
}