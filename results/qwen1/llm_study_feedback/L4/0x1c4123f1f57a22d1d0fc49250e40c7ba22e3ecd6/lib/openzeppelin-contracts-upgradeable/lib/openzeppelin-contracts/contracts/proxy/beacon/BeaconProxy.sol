// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.2.0) (proxy/beacon/BeaconProxy.sol)

pragma solidity ^0.8.22;

abstract contract Proxy {
    function _implementation() internal view virtual returns (address);

    receive() external payable virtual {
        // Solang for Solana does not support delegatecall or inline assembly.
        // This is a placeholder to allow compilation.
        address impl = _implementation();
        require(impl != address(0), "No implementation");
    }

    fallback() external virtual {
        // Solang for Solana does not support delegatecall or inline assembly.
        // This is a placeholder to allow compilation.
        address impl = _implementation();
        require(impl != address(0), "No implementation");
    }
}

library ERC1967Utils {
    bytes32 internal constant BEACON_SLOT = 0xa3f0ad74e5423aebfd80d3ef4346578335a9a72aeaee59ff6cb3582b35133d50;

    function upgradeBeaconToAndCall(address beacon, bytes memory data) internal {
        // Solang for Solana does not support EVM storage slots or delegatecall.
        // This is a no-op placeholder to allow compilation.
        require(beacon != address(0), "ERC1967: new beacon is the zero address");
    }
}

contract BeaconProxy is Proxy {
    address private _beacon;

    constructor(address beacon, bytes memory data) payable {
        ERC1967Utils.upgradeBeaconToAndCall(beacon, data);
        _beacon = beacon;
    }

    function _implementation() internal view virtual override returns (address) {
        // Solang for Solana does not support calling external interfaces via address cast.
        // Return the beacon address as a placeholder.
        return _getBeacon();
    }

    function _getBeacon() internal view virtual returns (address) {
        return _beacon;
    }
}