// SPDX-License-Identifier: MIT
pragma solidity ^0.8.8;

library ECDSA {
    function toTypedDataHash(bytes32 domainSeparator, bytes32 structHash) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked("\x19\x01", domainSeparator, structHash));
    }
}

type ShortString is bytes32;

library ShortStrings {
    function toShortStringWithFallback(string memory value, string storage fallbackVar) internal returns (ShortString) {
        fallbackVar = value;
        bytes32 result;
        uint len = bytes(value).length;
        if (len > 31) len = 31;
        assembly {
            result := mload(add(value, 32))
            result := or(and(result, not(shl(mul(len, 8), sub(shl(248, 1), 1)))), shl(248, len))
        }
        return ShortString.wrap(result);
    }

    function toStringWithFallback(ShortString ss, string storage fallbackVar) internal view returns (string memory) {
        bytes32 raw = ShortString.unwrap(ss);
        uint len = uint(uint8(raw[31]));
        if (len == 0 && bytes(fallbackVar).length > 0) {
            return fallbackVar;
        }
        bytes memory result = new bytes(len);
        for (uint i = 0; i < len; i++) {
            result[i] = raw[i];
        }
        return string(result);
    }
}

interface IERC5267 {
    function eip712Domain()
        external
        view
        returns (
            bytes1 fields,
            string memory name,
            string memory version,
            uint256 chainId,
            address verifyingContract,
            bytes32 salt,
            uint256[] memory extensions
        );
}

abstract contract EIP712 is IERC5267 {
    using ShortStrings for *;

    bytes32 private constant _TYPE_HASH =
        keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)");

    bytes32 private immutable _cachedDomainSeparator;
    uint256 private immutable _cachedChainId;
    address private immutable _cachedThis;

    bytes32 private immutable _hashedName;
    bytes32 private immutable _hashedVersion;

    ShortString private immutable _name;
    ShortString private immutable _version;
    string private _nameFallback;
    string private _versionFallback;

    constructor(string memory name, string memory version) {
        _name = name.toShortStringWithFallback(_nameFallback);
        _version = version.toShortStringWithFallback(_versionFallback);
        _hashedName = keccak256(bytes(name));
        _hashedVersion = keccak256(bytes(version));

        _cachedChainId = 1;
        _cachedDomainSeparator = _buildDomainSeparator();
        _cachedThis = address(this);
    }

    function _domainSeparatorV4() internal view returns (bytes32) {
        if (address(this) == _cachedThis && 1 == _cachedChainId) {
            return _cachedDomainSeparator;
        } else {
            return _buildDomainSeparator();
        }
    }

    function _buildDomainSeparator() private view returns (bytes32) {
        return keccak256(abi.encode(_TYPE_HASH, _hashedName, _hashedVersion, 1, address(this)));
    }

    function _hashTypedDataV4(bytes32 structHash) internal view virtual returns (bytes32) {
        return ECDSA.toTypedDataHash(_domainSeparatorV4(), structHash);
    }

    function eip712Domain()
        public
        view
        virtual
        override
        returns (
            bytes1 fields,
            string memory name,
            string memory version,
            uint256 chainId,
            address verifyingContract,
            bytes32 salt,
            uint256[] memory extensions
        )
    {
        return (
            hex"0f",
            _name.toStringWithFallback(_nameFallback),
            _version.toStringWithFallback(_versionFallback),
            1,
            address(this),
            bytes32(0),
            new uint256[](0)
        );
    }
}