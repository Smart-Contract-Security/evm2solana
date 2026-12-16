// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

interface IERC20 {
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

@program_id("AirdrpV21111111111111111111111111111111111")
contract AirdropperV2 {
    @payer(payer)
    constructor(address payer) {
        _owner = payer;
    }

    address private _owner;

    modifier onlyOwner() {
        require(tx.accounts[0].key == _owner);
        _;
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function airdropTokens(
        address token,
        address[] calldata recipients,
        uint256[] calldata amounts
    ) external onlyOwner {
        uint256 length = recipients.length;
        unchecked {
            for (uint256 i = 0; i < length; i++) {
                IERC20(token).transferFrom(
                    tx.accounts[0].key,
                    recipients[i],
                    amounts[i]
                );
            }
        }
    }
}