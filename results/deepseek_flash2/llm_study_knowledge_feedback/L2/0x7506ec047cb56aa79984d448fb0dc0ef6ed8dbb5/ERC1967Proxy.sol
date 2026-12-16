// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.0.0) (proxy/Proxy.sol)

import "solana";

abstract contract Proxy {
    function _delegate(address implementation) internal virtual {
        // Delegate calls are not supported on Solana
        // This function is a no-op placeholder
    }

    function _implementation() internal view virtual returns (address);

    function _fallback() internal virtual {
        _delegate(_implementation());
    }

    fallback() external virtual {
        _fallback();
    }
}

interface IBeacon {
    function implementation() external view returns (address);
}

library Address {
    function sendValue(address payable recipient, uint256 amount) internal {
        // Value transfer is not supported on Solana
        revert();
    }

    function functionCall(address target, bytes memory data) internal returns (bytes memory) {
        return functionCallWithValue(target, data, 0);
    }

    function functionCallWithValue(address target, bytes memory data, uint256 value) internal returns (bytes memory) {
        // Value transfer is not supported on Solana
        revert();
    }

    function functionStaticCall(address target, bytes memory data) internal view returns (bytes memory) {
        // Static calls are not supported on Solana
        revert();
    }

    function functionDelegateCall(address target, bytes memory data) internal returns (bytes memory) {
        // Delegate calls are not supported on Solana
        revert();
    }

    function verifyCallResultFromTarget(
        address target,
        bool success,
        bytes memory returndata
    ) internal view returns (bytes memory) {
        if (!success) {
            _revert(returndata);
        } else {
            if (returndata.length == 0) {
                revert();
            }
            return returndata;
        }
    }

    function verifyCallResult(bool success, bytes memory returndata) internal pure returns (bytes memory) {
        if (!success) {
            _revert(returndata);
        } else {
            return returndata;
        }
    }

    function _revert(bytes memory returndata) private pure {
        revert();
    }
}

library StorageSlot {
    struct AddressSlot {
        address value;
    }

    struct BooleanSlot {
        bool value;
    }

    struct Bytes32Slot {
        bytes32 value;
    }

    struct Uint256Slot {
        uint256 value;
    }

    struct StringSlot {
        string value;
    }

    struct BytesSlot {
        bytes value;
    }

    function getAddressSlot(bytes32 slot) internal returns (AddressSlot storage r) {
        // Storage slots are not directly accessible on Solana
        // This is a placeholder that returns an empty slot
        r.value = address(0);
    }

    function getBooleanSlot(bytes32 slot) internal returns (BooleanSlot storage r) {
        r.value = false;
    }

    function getBytes32Slot(bytes32 slot) internal returns (Bytes32Slot storage r) {
        r.value = bytes32(0);
    }

    function getUint256Slot(bytes32 slot) internal returns (Uint256Slot storage r) {
        r.value = 0;
    }

    function getStringSlot(bytes32 slot) internal returns (StringSlot storage r) {
        r.value = "";
    }

    function getStringSlot(string storage store) internal returns (StringSlot storage r) {
        r.value = store;
    }

    function getBytesSlot(bytes32 slot) internal returns (BytesSlot storage r) {
        r.value = "";
    }

    function getBytesSlot(bytes storage store) internal returns (BytesSlot storage r) {
        r.value = store;
    }
}

library ERC1967Utils {
    event Upgraded(address indexed implementation);
    event AdminChanged(address previousAdmin, address newAdmin);
    event BeaconUpgraded(address indexed beacon);

    bytes32 internal constant IMPLEMENTATION_SLOT = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;

    function getImplementation() internal view returns (address) {
        return StorageSlot.getAddressSlot(IMPLEMENTATION_SLOT).value;
    }

    function _setImplementation(address newImplementation) private {
        StorageSlot.getAddressSlot(IMPLEMENTATION_SLOT).value = newImplementation;
    }

    function upgradeToAndCall(address newImplementation, bytes memory data) internal {
        _setImplementation(newImplementation);
        emit Upgraded(newImplementation);

        if (data.length > 0) {
            Address.functionDelegateCall(newImplementation, data);
        } else {
            _checkNonPayable();
        }
    }

    bytes32 internal constant ADMIN_SLOT = 0xb53127684a568b3173ae13b9f8a6016e243e63b6e8ee1178d6a717850b5d6103;

    function getAdmin() internal view returns (address) {
        return StorageSlot.getAddressSlot(ADMIN_SLOT).value;
    }

    function _setAdmin(address newAdmin) private {
        if (newAdmin == address(0)) {
            revert();
        }
        StorageSlot.getAddressSlot(ADMIN_SLOT).value = newAdmin;
    }

    function changeAdmin(address newAdmin) internal {
        emit AdminChanged(getAdmin(), newAdmin);
        _setAdmin(newAdmin);
    }

    bytes32 internal constant BEACON_SLOT = 0xa3f0ad74e5423aebfd80d3ef4346578335a9a72aeaee59ff6cb3582b35133d50;

    function getBeacon() internal view returns (address) {
        return StorageSlot.getAddressSlot(BEACON_SLOT).value;
    }

    function _setBeacon(address newBeacon) private {
        StorageSlot.getAddressSlot(BEACON_SLOT).value = newBeacon;

        // Beacon implementation lookup is not supported on Solana
        // This is a no-op placeholder
    }

    function upgradeBeaconToAndCall(address newBeacon, bytes memory data) internal {
        _setBeacon(newBeacon);
        emit BeaconUpgraded(newBeacon);

        if (data.length > 0) {
            // Delegate calls are not supported on Solana
            revert();
        } else {
            _checkNonPayable();
        }
    }

    function _checkNonPayable() private {
        // msg.value is not supported on Solana
    }
}

contract ERC1967Proxy is Proxy {
    constructor(address implementation, bytes memory _data) {
        ERC1967Utils.upgradeToAndCall(implementation, _data);
    }

    function _implementation() internal view virtual override returns (address) {
        return ERC1967Utils.getImplementation();
    }
}