library DepositDataLib {
    bytes32 private constant UPPER_128_MASK =
        0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF00000000000000000000000000000000;

    function computeTopUpDepositDataRoot(
        bytes memory _pubkey,
        uint64 _amount,
        bytes32 _wc
    ) internal pure returns (bytes32 result) {
        bytes32 pubkeyRoot = computePubkeyRoot(_pubkey);
        bytes32 amountRoot = toLittleEndian64(_amount / 1000000000);
        bytes32 zsr = ConstantLib.ZERO_SIGNATURE_ROOT;

        bytes memory leftInput = abi.encodePacked(pubkeyRoot, _wc);
        bytes32 left = sha256(leftInput);

        bytes memory rightInput = abi.encodePacked(amountRoot, zsr);
        bytes32 right = sha256(rightInput);

        bytes memory finalInput = abi.encodePacked(left, right);
        result = sha256(finalInput);
    }

    function computeActivationDepositDataRoot(
        bytes memory _pubkey,
        uint64 _amount,
        bytes32 _wc,
        bytes memory _signature
    ) internal pure returns (bytes32 result) {
        bytes32 pubkeyRoot = computePubkeyRoot(_pubkey);
        bytes32 signatureRoot = computeSignatureRoot(_signature);
        bytes32 amountRoot = toLittleEndian64(_amount / 1000000000);

        bytes memory leftInput = abi.encodePacked(pubkeyRoot, _wc);
        bytes32 left = sha256(leftInput);

        bytes memory rightInput = abi.encodePacked(amountRoot, signatureRoot);
        bytes32 right = sha256(rightInput);

        bytes memory finalInput = abi.encodePacked(left, right);
        result = sha256(finalInput);
    }

    function computePubkeyRoot(bytes memory _pubkey) internal pure returns (bytes32 result) {
        bytes32 word0;
        bytes32 word1;
        assembly {
            word0 := mload(add(_pubkey, 0x20))
            word1 := and(mload(add(_pubkey, 0x40)), 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF00000000000000000000000000000000)
        }
        bytes memory buf = abi.encodePacked(word0, word1);
        result = sha256(buf);
    }

    function computeSignatureRoot(bytes memory _signature) internal pure returns (bytes32 result) {
        bytes32 hash1;
        bytes32 hash2;
        assembly {
            let sigData := add(_signature, 0x20)
            let ptr := mload(0x40)
            mstore(ptr, 64)
            mstore(add(ptr, 0x20), mload(sigData))
            mstore(add(ptr, 0x40), mload(add(sigData, 0x20)))
            hash1 := keccak256(add(ptr, 0x20), 64)
        }
        bytes memory part1 = new bytes(64);
        assembly {
            let sigData := add(_signature, 0x20)
            mstore(add(part1, 0x20), mload(sigData))
            mstore(add(part1, 0x40), mload(add(sigData, 0x20)))
        }
        hash1 = sha256(part1);

        bytes32 sigWord;
        assembly {
            sigWord := mload(add(add(_signature, 0x20), 64))
        }
        bytes memory part2 = abi.encodePacked(sigWord, bytes32(0));
        hash2 = sha256(part2);

        bytes memory finalInput = abi.encodePacked(hash1, hash2);
        result = sha256(finalInput);
    }

    function toLittleEndian64(uint64 _value) internal pure returns (bytes32) {
        _value = ((_value & 0xFF00FF00FF00FF00) >> 8) | ((_value & 0x00FF00FF00FF00FF) << 8);
        _value = ((_value & 0xFFFF0000FFFF0000) >> 16) | ((_value & 0x0000FFFF0000FFFF) << 16);
        _value = (_value >> 32) | (_value << 32);
        return bytes32(uint256(_value) << 192);
    }
}