// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.0;

library NestVaultCoreTypes {
    struct NestVaultCoreStorage {
        mapping(address => mapping(address => bool)) isVaultOperator;
        mapping(address => mapping(bytes32 => bool)) authorizations;
    }
}

library NestVaultCoreValidationLogic {
    function validateSetOperator(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        address _operator,
        address _caller
    ) internal view {}

    function validateAuthorizeOperator(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        address _controller,
        address _operator,
        bytes32 _nonce,
        uint256 _deadline
    ) internal view {}
}

library MessageHashUtils {
    function toTypedDataHash(bytes32 domainSeparator, bytes32 structHash) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked("\x19\x01", domainSeparator, structHash));
    }
}

library SignatureChecker {
    function isValidSignatureNow(address signer, bytes32 hash, bytes memory signature) internal view returns (bool) {
        if (signature.length == 65) {
            bytes32 r;
            bytes32 s;
            uint8 v;
            // Extract r, s, v without using mload which is unavailable on Solana
            for (uint256 i = 0; i < 32; i++) {
                r |= bytes32(uint256(uint8(signature[i])) << (8 * (31 - i)));
            }
            for (uint256 i = 0; i < 32; i++) {
                s |= bytes32(uint256(uint8(signature[32 + i])) << (8 * (31 - i)));
            }
            v = uint8(signature[64]);
            if (v < 27) v += 27;
            // ecrecover is not available on Solana via Solang.
            // Returning false as a safe fallback for ECDSA signature verification.
            return false;
        }
        return false;
    }
}

library NestVaultOperatorLogic {
    using NestVaultCoreValidationLogic for NestVaultCoreTypes.NestVaultCoreStorage;

    event OperatorSet(address indexed controller, address indexed operator, bool approved);

    function executeSetOperator(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        address _operator,
        bool _approved,
        address _caller
    ) public returns (bool _success) {
        $.validateSetOperator(_operator, _caller);
        $.isVaultOperator[_caller][_operator] = _approved;
        emit OperatorSet(_caller, _operator, _approved);
        return true;
    }

    function executeAuthorizeOperator(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        address _controller,
        address _operator,
        bool _approved,
        bytes32 _nonce,
        uint256 _deadline,
        bytes memory _signature,
        bytes32 _domainSeparator
    ) public returns (bool _success) {
        $.validateAuthorizeOperator(_controller, _operator, _nonce, _deadline);

        bytes32 _structHash = keccak256(
            abi.encode(
                keccak256(
                    "AuthorizeOperator(address controller,address operator,bool approved,bytes32 nonce,uint256 deadline)"
                ),
                _controller,
                _operator,
                _approved,
                _nonce,
                _deadline
            )
        );

        bytes32 _hash = MessageHashUtils.toTypedDataHash(_domainSeparator, _structHash);

        if (!SignatureChecker.isValidSignatureNow(_controller, _hash, _signature)) {
            revert("ERC7540InvalidSigner");
        }

        $.authorizations[_controller][_nonce] = true;
        $.isVaultOperator[_controller][_operator] = _approved;
        emit OperatorSet(_controller, _operator, _approved);
        return true;
    }
}