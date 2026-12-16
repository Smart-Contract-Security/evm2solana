// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

library MessageHashUtils {
    function toTypedDataHash(bytes32 domainSeparator, bytes32 structHash) internal pure returns (bytes32 digest) {
        bytes memory data = abi.encodePacked(hex"1901", domainSeparator, structHash);
        digest = keccak256(data);
    }
}

interface IERC5267 {
    event EIP712DomainChanged();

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

abstract contract Initializable {
    bool private _initialized;
    bool private _initializing;

    modifier onlyInitializing() {
        require(_initializing || !_initialized, "Initializable: not initializing");
        _;
    }
}

abstract contract EIP712Upgradeable is Initializable, IERC5267 {
    bytes32 private constant TYPE_HASH =
        keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)");

    struct EIP712Storage {
        bytes32 _hashedName;
        bytes32 _hashedVersion;
        string _name;
        string _version;
    }

    EIP712Storage private _eip712Storage;

    function __EIP712_init(string memory name, string memory version) internal onlyInitializing {
        __EIP712_init_unchained(name, version);
    }

    function __EIP712_init_unchained(string memory name, string memory version) internal onlyInitializing {
        _eip712Storage._name = name;
        _eip712Storage._version = version;
        _eip712Storage._hashedName = bytes32(0);
        _eip712Storage._hashedVersion = bytes32(0);
    }

    function _domainSeparatorV4() internal view returns (bytes32) {
        return _buildDomainSeparator();
    }

    function _getChainId() private view returns (uint256) {
        return 0;
    }

    function _buildDomainSeparator() private view returns (bytes32) {
        return keccak256(abi.encode(TYPE_HASH, _EIP712NameHash(), _EIP712VersionHash(), _getChainId(), address(this)));
    }

    function _hashTypedDataV4(bytes32 structHash) internal view virtual returns (bytes32) {
        return MessageHashUtils.toTypedDataHash(_domainSeparatorV4(), structHash);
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
        require(_eip712Storage._hashedName == bytes32(0) && _eip712Storage._hashedVersion == bytes32(0), "EIP712: Uninitialized");

        uint256[] memory exts = new uint256[](0);
        return (
            hex"0f",
            _EIP712Name(),
            _EIP712Version(),
            _getChainId(),
            address(this),
            bytes32(0),
            exts
        );
    }

    function _EIP712Name() internal view virtual returns (string memory) {
        return _eip712Storage._name;
    }

    function _EIP712Version() internal view virtual returns (string memory) {
        return _eip712Storage._version;
    }

    function _EIP712NameHash() internal view returns (bytes32) {
        string memory name = _EIP712Name();
        if (bytes(name).length > 0) {
            return keccak256(bytes(name));
        } else {
            bytes32 hashedName = _eip712Storage._hashedName;
            if (hashedName != bytes32(0)) {
                return hashedName;
            } else {
                return keccak256("");
            }
        }
    }

    function _EIP712VersionHash() internal view returns (bytes32) {
        string memory version = _EIP712Version();
        if (bytes(version).length > 0) {
            return keccak256(bytes(version));
        } else {
            bytes32 hashedVersion = _eip712Storage._hashedVersion;
            if (hashedVersion != bytes32(0)) {
                return hashedVersion;
            } else {
                return keccak256("");
            }
        }
    }
}