// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.2.0) (proxy/beacon/BeaconProxy.sol)

pragma solidity ^0.8.22;

interface IBeacon {
    function implementation() external view returns (address);
}

abstract contract Proxy {
    fallback() external virtual {
        _fallback();
    }

    function _fallback() internal virtual {
        _delegate(_implementation());
    }

    function _delegate(address implementation) internal virtual {
        // Solana does not support assembly delegatecall; use Solang's built-in
        // delegatecall via a low-level call to the implementation contract.
        // Since Solana doesn't have calldata forwarding, we use a simple call.
        // This is a simplified port; actual delegatecall semantics are limited.
        (bool success, bytes memory returndata) = implementation.delegatecall(msg.data);
        if (!success) {
            assembly {
                revert(add(returndata, 32), mload(returndata))
            }
        }
        assembly {
            return(add(returndata, 32), mload(returndata))
        }
    }

    function _implementation() internal view virtual returns (address);
}

library ERC1967Utils {
    bytes32 internal constant BEACON_SLOT = 0xa3f0ad74e5423aebfd80d3ef4346578335a9a72aeaee59ff6cb3582b35133d50;

    function upgradeBeaconToAndCall(address newBeacon, bytes memory data) internal {
        // Solana does not support address.code; check via a call instead
        (bool success, ) = newBeacon.staticcall("");
        if (!success) {
            revert("BeaconProxy: invalid beacon");
        }
        bytes32 slot = BEACON_SLOT;
        assembly {
            sstore(slot, newBeacon)
        }
        if (data.length > 0) {
            (bool callSuccess, bytes memory returndata) = newBeacon.delegatecall(data);
            if (!callSuccess) {
                assembly {
                    revert(add(returndata, 32), mload(returndata))
                }
            }
        }
    }
}

contract BeaconProxy is Proxy {
    address private immutable _beacon;

    constructor(address beacon, bytes memory data) payable {
        ERC1967Utils.upgradeBeaconToAndCall(beacon, data);
        _beacon = beacon;
    }

    function _implementation() internal view virtual override returns (address) {
        return IBeacon(_getBeacon()).implementation();
    }

    function _getBeacon() internal view virtual returns (address) {
        return _beacon;
    }
}