library DepositDataKeys {
    bytes32 private constant UPPER_128_MASK =
        0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF00000000000000000000000000000000;

    function _entryOffset(
        bytes32 _position,
        uint64 _vaultIndex,
        uint64 _entryIndex
    ) private pure returns (uint64 offset) {
        bytes memory buf = abi.encodePacked(_position, _vaultIndex, _entryIndex);
        bytes32 h = sha256(buf);
        uint64 result;
        assembly {
            result := mload(add(h, 32))
        }
        offset = result;
    }

    function saveEntry(
        mapping(uint64 => bytes32) storage store,
        bytes32 _position,
        uint64 _vaultIndex,
        uint64 _entryIndex,
        bytes memory _pubkey,
        bytes memory _signature
    ) internal {
        uint64 base = _entryOffset(_position, _vaultIndex, _entryIndex);
        bytes32 w0;
        bytes32 w1;
        bytes32 s0;
        bytes32 s1;
        bytes32 s2;
        assembly {
            w0 := mload(add(_pubkey, 0x20))
            w1 := and(mload(add(_pubkey, 0x40)), UPPER_128_MASK)
            let sig := add(_signature, 0x20)
            s0 := mload(sig)
            s1 := mload(add(sig, 0x20))
            s2 := mload(add(sig, 0x40))
        }
        store[base] = w0;
        store[base + 1] = w1;
        store[base + 2] = s0;
        store[base + 3] = s1;
        store[base + 4] = s2;
    }

    function loadEntry(
        mapping(uint64 => bytes32) storage store,
        bytes32 _position,
        uint64 _vaultIndex,
        uint64 _entryIndex
    ) internal view returns (bytes memory pubkey, bytes memory signature) {
        uint64 base = _entryOffset(_position, _vaultIndex, _entryIndex);
        pubkey = new bytes(48);
        signature = new bytes(96);
        bytes32 slot0 = store[base];
        bytes32 slot1 = store[base + 1];
        bytes32 slot2 = store[base + 2];
        bytes32 slot3 = store[base + 3];
        bytes32 slot4 = store[base + 4];
        assembly {
            mstore(add(pubkey, 0x30), shr(128, slot1))
            mstore(add(pubkey, 0x20), slot0)
            let sig := add(signature, 0x20)
            mstore(sig, slot2)
            mstore(add(sig, 0x20), slot3)
            mstore(add(sig, 0x40), slot4)
        }
    }

    function loadPubkey(
        mapping(uint64 => bytes32) storage store,
        bytes32 _position,
        uint64 _vaultIndex,
        uint64 _entryIndex
    ) internal view returns (bytes memory pubkey) {
        uint64 base = _entryOffset(_position, _vaultIndex, _entryIndex);
        pubkey = new bytes(48);
        bytes32 slot0 = store[base];
        bytes32 slot1 = store[base + 1];
        assembly {
            mstore(add(pubkey, 0x30), shr(128, slot1))
            mstore(add(pubkey, 0x20), slot0)
        }
    }

    function clearEntry(
        mapping(uint64 => bytes32) storage store,
        bytes32 _position,
        uint64 _vaultIndex,
        uint64 _entryIndex
    ) internal {
        uint64 base = _entryOffset(_position, _vaultIndex, _entryIndex);
        store[base] = bytes32(0);
        store[base + 1] = bytes32(0);
        store[base + 2] = bytes32(0);
        store[base + 3] = bytes32(0);
        store[base + 4] = bytes32(0);
    }
}