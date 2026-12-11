// SPDX-License-Identifier: MIT

pragma solidity ^0.8.22;

abstract contract UUPSUpgradeable {
    address private _implementation;

    event Upgraded(address indexed implementation);

    function _authorizeUpgrade(address newImplementation) internal virtual;

    function upgradeTo(address newImplementation) public virtual {
        _authorizeUpgrade(newImplementation);
        _implementation = newImplementation;
        emit Upgraded(newImplementation);
    }

    function proxiableUUID() external pure virtual returns (bytes32) {
        return keccak256("eip1967.proxy.implementation");
    }
}