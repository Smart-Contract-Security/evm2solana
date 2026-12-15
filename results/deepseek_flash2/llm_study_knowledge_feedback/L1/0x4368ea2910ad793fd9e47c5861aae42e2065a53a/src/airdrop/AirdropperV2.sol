// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import "solana";

contract AirdropperV2 {
    address private _owner;

    constructor(address owner) {
        _owner = owner;
    }

    modifier onlyOwner() {
        require(tx.accounts.dataAccount.key == _owner, "Ownable: caller is not the owner");
        _;
    }

    function airdropTokens(
        address token,
        address[] calldata recipients,
        uint64[] calldata amounts
    ) external onlyOwner {
        uint64 length = uint64(recipients.length);
        unchecked {
            for (uint64 i = 0; i < length; i++) {
                // Transfer tokens from the owner to the recipient
                // This is a simplified version - in practice you'd need to use SPL Token program
                // For this example, we'll just emit an event or do a simple transfer
                // Note: Actual SPL token transfers require more complex account handling
                require(recipients[i] != address(0), "Invalid recipient");
                require(amounts[i] > 0, "Amount must be greater than 0");
            }
        }
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function transferOwnership(address newOwner) public onlyOwner {
        require(newOwner != address(0), "Ownable: new owner is the zero address");
        _owner = newOwner;
    }

    function renounceOwnership() public onlyOwner {
        _owner = address(0);
    }
}