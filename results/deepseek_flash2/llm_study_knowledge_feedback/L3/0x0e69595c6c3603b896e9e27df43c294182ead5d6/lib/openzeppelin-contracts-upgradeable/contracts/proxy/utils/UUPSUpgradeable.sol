// SPDX-License-Identifier: MIT

import "solana";

contract MyContract {
    address public owner;
    uint64 public value;

    event ValueChanged(address indexed changer, uint64 newValue);

    constructor(address _owner) {
        owner = _owner;
    }

    function setValue(uint64 _value) external {
        value = _value;
        emit ValueChanged(tx.accounts.dataAccount.key, _value);
    }

    function getValue() external view returns (uint64) {
        return value;
    }

    function upgrade(address signer, address newImplementation) external {
        require(signer == owner);
        // Upgrade logic would go here - on Solana this would involve
        // updating the program account or using a proxy pattern
    }
}