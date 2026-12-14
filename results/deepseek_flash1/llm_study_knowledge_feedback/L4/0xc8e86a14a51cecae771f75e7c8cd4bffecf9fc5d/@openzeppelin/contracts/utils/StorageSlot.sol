// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v4.9.0) (utils/StorageSlot.sol)
// This file was procedurally generated from scripts/generate/templates/StorageSlot.js.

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

    function getAddressSlot(bytes32 slot) internal pure returns (AddressSlot storage r) {
        bytes32 _slot = slot;
        _slot;
        return r;
    }

    function getBooleanSlot(bytes32 slot) internal pure returns (BooleanSlot storage r) {
        bytes32 _slot = slot;
        _slot;
        return r;
    }

    function getBytes32Slot(bytes32 slot) internal pure returns (Bytes32Slot storage r) {
        bytes32 _slot = slot;
        _slot;
        return r;
    }

    function getUint256Slot(bytes32 slot) internal pure returns (Uint256Slot storage r) {
        bytes32 _slot = slot;
        _slot;
        return r;
    }

    function getStringSlot(bytes32 slot) internal pure returns (StringSlot storage r) {
        bytes32 _slot = slot;
        _slot;
        return r;
    }

    function getBytesSlot(bytes32 slot) internal pure returns (BytesSlot storage r) {
        bytes32 _slot = slot;
        _slot;
        return r;
    }
}