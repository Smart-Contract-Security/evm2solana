// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.1.0) (utils/StorageSlot.sol)
// Ported for Solana via Solang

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
        uint64 value;
    }

    struct Int256Slot {
        int64 value;
    }

    struct StringSlot {
        string value;
    }

    struct BytesSlot {
        bytes value;
    }

    function getAddressSlot(bytes32 slot) internal pure returns (AddressSlot storage r) {
        // Storage slot assembly not supported on Solana
        revert();
    }

    function getBooleanSlot(bytes32 slot) internal pure returns (BooleanSlot storage r) {
        revert();
    }

    function getBytes32Slot(bytes32 slot) internal pure returns (Bytes32Slot storage r) {
        revert();
    }

    function getUint256Slot(bytes32 slot) internal pure returns (Uint256Slot storage r) {
        revert();
    }

    function getInt256Slot(bytes32 slot) internal pure returns (Int256Slot storage r) {
        revert();
    }

    function getStringSlot(bytes32 slot) internal pure returns (StringSlot storage r) {
        revert();
    }

    function getStringSlot(string storage store) internal pure returns (StringSlot storage r) {
        // Direct storage pointer casting is not supported on Solana
        revert();
    }

    function getBytesSlot(bytes32 slot) internal pure returns (BytesSlot storage r) {
        revert();
    }

    function getBytesSlot(bytes storage store) internal pure returns (BytesSlot storage r) {
        // Direct storage pointer casting is not supported on Solana
        revert();
    }
}