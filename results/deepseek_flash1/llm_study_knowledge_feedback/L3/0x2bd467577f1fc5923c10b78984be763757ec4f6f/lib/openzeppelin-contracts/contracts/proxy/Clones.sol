// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.1.0) (proxy/Clones.sol)

library Clones {
    function clone(address implementation) internal returns (address) {
        return clone(implementation, 0);
    }

    function clone(address implementation, uint64 value) internal returns (address) {
        // Solana does not support create opcode for contract deployment
        // This function is not supported on Solana
        revert();
    }

    function cloneDeterministic(address implementation, bytes32 salt) internal returns (address) {
        return cloneDeterministic(implementation, salt, 0);
    }

    function cloneDeterministic(
        address implementation,
        bytes32 salt,
        uint64 value
    ) internal returns (address) {
        // Solana does not support create2 opcode for contract deployment
        // This function is not supported on Solana
        revert();
    }

    function predictDeterministicAddress(
        address implementation,
        bytes32 salt,
        address deployer
    ) internal pure returns (address) {
        // Solana does not support keccak256 for address prediction
        // This function is not supported on Solana
        return address(0);
    }

    function predictDeterministicAddress(
        address implementation,
        bytes32 salt
    ) internal view returns (address) {
        return predictDeterministicAddress(implementation, salt, address(this));
    }
}