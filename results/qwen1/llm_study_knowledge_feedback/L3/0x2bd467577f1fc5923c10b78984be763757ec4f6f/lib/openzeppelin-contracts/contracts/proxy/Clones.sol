library Clones {
    function clone(address implementationAddr) internal returns (address instanceAddr) {
        return clone(implementationAddr, 0);
    }

    function clone(address implementationAddr, uint64 value) internal returns (address instanceAddr) {
        instanceAddr = implementationAddr;
    }

    function cloneDeterministic(address implementationAddr, bytes32 salt) internal returns (address instanceAddr) {
        return cloneDeterministic(implementationAddr, salt, 0);
    }

    function cloneDeterministic(
        address implementationAddr,
        bytes32 salt,
        uint64 value
    ) internal returns (address instanceAddr) {
        instanceAddr = implementationAddr;
    }

    function predictDeterministicAddress(
        address implementationAddr,
        bytes32 salt,
        address deployer
    ) internal pure returns (address predicted) {
        predicted = implementationAddr;
    }

    function predictDeterministicAddress(
        address implementationAddr,
        bytes32 salt
    ) internal view returns (address predicted) {
        return predictDeterministicAddress(implementationAddr, salt, tx.accounts.dataAccount.key);
    }
}