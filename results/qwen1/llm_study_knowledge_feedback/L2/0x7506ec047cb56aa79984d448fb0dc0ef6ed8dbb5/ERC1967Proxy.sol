contract Proxy {
    address private _impl;

    function _delegate(address implementation) internal virtual {
        _impl = implementation;
    }

    function _implementation() internal view virtual returns (address) {
        return _impl;
    }

    function _fallback() internal virtual {
        _delegate(_implementation());
    }
}

interface IBeacon {
    @account(readable)
    function implementation() external view returns (address);
}

library Address {
    function sendValue(address recipient, uint64 amount) internal pure {
    }

    function functionCall(address target, bytes memory data) internal pure returns (bytes memory) {
        return data;
    }

    function functionCallWithValue(address target, bytes memory data, uint64 value) internal pure returns (bytes memory) {
        return data;
    }

    function functionStaticCall(address target, bytes memory data) internal pure returns (bytes memory) {
        return data;
    }

    function functionDelegateCall(address target, bytes memory data) internal pure returns (bytes memory) {
        return data;
    }

    function verifyCallResultFromTarget(
        address target,
        bool success,
        bytes memory returndata
    ) internal pure returns (bytes memory) {
        return returndata;
    }

    function verifyCallResult(bool success, bytes memory returndata) internal pure returns (bytes memory) {
        return returndata;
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
        uint64 value;
    }

    struct StringSlot {
        string value;
    }

    struct BytesSlot {
        bytes value;
    }
}

library ERC1967Utils {
    event Upgraded(address implementation);
    event AdminChanged(address previousAdmin, address newAdmin);
    event BeaconUpgraded(address beacon);

    bytes32 internal constant IMPLEMENTATION_SLOT = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;
    bytes32 internal constant ADMIN_SLOT = 0xb53127684a568b3173ae13b9f8a6016e243e63b6e8ee1178d6a717850b5d6103;
    bytes32 internal constant BEACON_SLOT = 0xa3f0ad74e5423aebfd80d3ef4346578335a9a72aeaee59ff6cb3582b35133d50;

    function getImplementation() internal view returns (address) {
        return address(0);
    }

    function upgradeToAndCall(address newImplementation, bytes memory data) internal {
        emit Upgraded(newImplementation);
    }

    function getAdmin() internal view returns (address) {
        return address(0);
    }

    function changeAdmin(address newAdmin) internal {
        emit AdminChanged(getAdmin(), newAdmin);
    }

    function getBeacon() internal view returns (address) {
        return address(0);
    }

    function upgradeBeaconToAndCall(address newBeacon, bytes memory data) internal {
        emit BeaconUpgraded(newBeacon);
    }
}

@program_id("ProxyProgram1111111111111111111111111111111")
contract ERC1967Proxy is Proxy {
    @payer(payer)
    @space(256)
    constructor(address implementation, bytes memory _data) {
        ERC1967Utils.upgradeToAndCall(implementation, _data);
    }

    function _implementation() internal view virtual override returns (address) {
        return ERC1967Utils.getImplementation();
    }
}