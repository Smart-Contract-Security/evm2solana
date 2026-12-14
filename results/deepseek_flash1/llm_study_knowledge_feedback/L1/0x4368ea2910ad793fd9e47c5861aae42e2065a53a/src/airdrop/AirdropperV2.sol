// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import "solana";

contract AirdropperV2 {
    address private _owner;

    constructor(address owner) {
        _owner = owner;
    }

    modifier onlyOwner() {
        require(tx.accounts.signer.key == _owner, "Ownable: caller is not the owner");
        _;
    }

    function airdropTokens(
        address token,
        address[] calldata recipients,
        uint64[] calldata amounts
    ) external onlyOwner {
        uint64 length = uint64(recipients.length);
        address tokenContract = token;
        unchecked {
            for (uint64 i = 0; i < length; i++) {
                // Transfer tokens from signer to recipient
                // This requires the token program to be called
                // For SPL tokens, we need to use the token program
                // The actual transfer would need to be done via the SPL token program
                // This is a simplified version that would need the token program account
                require(
                    tx.accounts.tokenProgram.key == address(0),
                    "Token program not provided"
                );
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