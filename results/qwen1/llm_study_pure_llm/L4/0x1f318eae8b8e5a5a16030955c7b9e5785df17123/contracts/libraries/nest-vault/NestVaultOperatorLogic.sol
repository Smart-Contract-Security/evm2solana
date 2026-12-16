// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.0;

library Errors {
    error ERC7540InvalidSigner();
}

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
    function isValidSignatureNow(address signer, bytes32 hash, bytes memory signature) internal pure returns (bool) {
        if (signature.length == 65) {
            bytes32 r;
            bytes32 s;
            uint8 v;
            assembly {
                r := mload(add(signature, 32))
                s := mload(add(signature, 64))
                v := byte(0, mload(add(signature, 96)))
            }
            address recovered = ecrecover(hash, v, r, s);
            return recovered != address(0) && recovered == signer;
        }
        return false;
    }
}

@program_id("NestVau1tOperatorLogic111111111111111111111111111")
contract NestVaultOperatorLogic {
    using NestVaultCoreValidationLogic for NestVaultCoreTypes.NestVaultCoreStorage;

    event OperatorSet(address indexed controller, address indexed operator, bool approved);

    NestVaultCoreTypes.NestVaultCoreStorage private $;

    @payer(payer)
    constructor() {}

    function executeSetOperator(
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
            revert Errors.ERC7540InvalidSigner();
        }

        $.authorizations[_controller][_nonce] = true;
        $.isVaultOperator[_controller][_operator] = _approved;
        emit OperatorSet(_controller, _operator, _approved);
        return true;
    }
}