// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.2.0) (proxy/beacon/BeaconProxy.sol)

pragma solidity ^0.8.22;

interface IBeacon {
    function implementation() external view returns (address);
}

abstract contract Proxy {
    function _implementation() internal view virtual returns (address);

    function _delegate(address impl) internal virtual {
        assembly {
            calldatacopy(0, 0, calldatasize())
            let result := delegatecall(gas(), impl, 0, calldatasize(), 0, 0)
            returndatacopy(0, 0, returndatasize())
            switch result
            case 0 { revert(0, returndatasize()) }
            default { return(0, returndatasize()) }
        }
    }

    function _fallback() internal virtual {
        _delegate(_implementation());
    }

    fallback() external payable virtual {
        _fallback();
    }

    receive() external payable virtual {
        _fallback();
    }
}

library ERC1967Utils {
    bytes32 internal constant BEACON_SLOT = 0xa3f0ad74e5423aebfd80d3ef4346578335a9a72aeaee59ff6cb3582b35133d50;

    function upgradeBeaconToAndCall(address beacon, bytes memory data) internal {
        bytes32 slot = BEACON_SLOT;
        address b = beacon;
        assembly {
            sstore(slot, b)
        }
        if (data.length > 0) {
            address impl = IBeacon(beacon).implementation();
            (bool success, ) = impl.delegatecall(data);
            require(success, "ERC1967Utils: beacon call failed");
        } else {
            require(msg.value == 0, "ERC1967Utils: non-empty data required for value");
        }
    }
}

@program_id("BeaconProxy11111111111111111111111111111111")
contract BeaconProxy is Proxy {
    @payer(payer)
    constructor(address beacon, bytes memory data) payable {
        ERC1967Utils.upgradeBeaconToAndCall(beacon, data);
    }

    function _implementation() internal view virtual override returns (address) {
        return IBeacon(_getBeacon()).implementation();
    }

    function _getBeacon() internal view virtual returns (address) {
        bytes32 slot = ERC1967Utils.BEACON_SLOT;
        address beacon;
        assembly {
            beacon := sload(slot)
        }
        return beacon;
    }
}