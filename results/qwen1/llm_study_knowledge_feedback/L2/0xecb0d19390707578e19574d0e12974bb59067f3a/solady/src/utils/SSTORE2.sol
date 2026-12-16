contract SSTORE2 {
    bytes32 internal constant CREATE3_PROXY_INITCODE_HASH =
        0x21c35dbe1b344a2488cf3321d6ce542f8e9f305544ff09e4993a62319a497c1f;

    mapping(address => bytes) private _store;

    function write(bytes memory data) internal returns (address pointer) {
        pointer = address(keccak256(data));
        _store[pointer] = data;
    }

    function writeCounterfactual(bytes memory data, bytes32 salt)
        internal
        returns (address pointer)
    {
        pointer = address(keccak256(abi.encodePacked(data, salt)));
        _store[pointer] = data;
    }

    function writeDeterministic(bytes memory data, bytes32 salt)
        internal
        returns (address pointer)
    {
        pointer = address(keccak256(abi.encodePacked(salt)));
        _store[pointer] = data;
    }

    function initCodeHash(bytes memory data) internal pure returns (bytes32 hash) {
        hash = keccak256(data);
    }

    function predictCounterfactualAddress(bytes memory data, bytes32 salt)
        internal
        view
        returns (address pointer)
    {
        pointer = predictCounterfactualAddress(data, salt, tx.accounts.dataAccount.key);
    }

    function predictCounterfactualAddress(bytes memory data, bytes32 salt, address deployer)
        internal
        pure
        returns (address predicted)
    {
        predicted = address(keccak256(abi.encodePacked(deployer, salt, data)));
    }

    function predictDeterministicAddress(bytes32 salt) internal view returns (address pointer) {
        pointer = predictDeterministicAddress(salt, tx.accounts.dataAccount.key);
    }

    function predictDeterministicAddress(bytes32 salt, address deployer)
        internal
        pure
        returns (address pointer)
    {
        pointer = address(keccak256(abi.encodePacked(deployer, salt)));
    }

    function read(address pointer) internal view returns (bytes memory data) {
        data = _store[pointer];
    }

    function read(address pointer, uint64 start) internal view returns (bytes memory data) {
        bytes memory stored = _store[pointer];
        if (start >= stored.length) {
            data = new bytes(0);
        } else {
            data = new bytes(stored.length - start);
            for (uint64 i = 0; i < data.length; i++) {
                data[i] = stored[start + i];
            }
        }
    }

    function read(address pointer, uint64 start, uint64 end)
        internal
        view
        returns (bytes memory data)
    {
        bytes memory stored = _store[pointer];
        if (end > stored.length) {
            end = uint64(stored.length);
        }
        if (start >= end) {
            data = new bytes(0);
        } else {
            data = new bytes(end - start);
            for (uint64 i = 0; i < data.length; i++) {
                data[i] = stored[start + i];
            }
        }
    }
}