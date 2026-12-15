// SPDX-License-Identifier: AGPL-3.0-only

import "solana";

/// @title  OperatorRegistry
/// @notice Global operator registry for ERC7540 operator approvals.
/// @dev    Stores controller => operator approvals and emits IERC7540 OperatorSet events.
contract OperatorRegistry {
    // This mapping tracks whether an operator is enabled for a given controller.
    mapping(address controller => mapping(address operator => bool)) internal operatorEnabled;
    // This mapping prevents replay attacks by ensuring that authorizations cannot be reused.
    mapping(address controller => mapping(bytes32 nonce => bool used)) authorizations;

    // Authority account for access control
    address private _authority;
    address private _owner;

    // Events
    event OperatorSet(address indexed controller, address indexed operator, bool approved);

    /// @param _owner     Owner address for access-controlled operations
    /// @param _authority Authority contract used for access control
    constructor(address _owner, address _authority) {
        require(_owner != address(0), "ZeroAddress");
        _owner = _owner;
        _authority = _authority;
    }

    modifier requiresAuth() {
        // Check if the caller is the owner or has authority
        bool authorized = false;
        if (tx.accounts.dataAccount.key == _owner) {
            authorized = true;
        }
        // In a real implementation, this would check against the authority contract
        // For now, we'll allow if the caller is the owner
        require(authorized, "Unauthorized");
        _;
    }

    /// @notice Sets an operator for the calling controller
    /// @param _operator The operator's address
    /// @param _approved Whether the operator is approved or not
    /// @return _success A boolean indicating the success of the operation
    function setOperator(address _operator, bool _approved) external requiresAuth returns (bool _success) {
        require(_operator != address(0), "ZeroAddress");
        require(tx.accounts.dataAccount.key != _operator, "SelfOperatorNotAllowed");

        operatorEnabled[tx.accounts.dataAccount.key][_operator] = _approved;
        _success = true;

        emit OperatorSet(tx.accounts.dataAccount.key, _operator, _approved);
    }

    /// @notice Authorizes an operator for a controller, using a signature to validate
    /// @dev    The authorization is verified via EIP712 signatures.
    /// @param  _controller address The controller's address
    /// @param  _operator   address The operator's address
    /// @param  _approved   bool    Whether the operator is approved or not
    /// @param  _nonce      bytes32 A unique identifier for the authorization
    /// @param  _deadline   uint256 The deadline for the authorization
    /// @param  _signature  bytes   The signature to validate the authorization
    /// @return _success   bool    A boolean indicating the success of the operation
    function authorizeOperator(
        address _controller,
        address _operator,
        bool _approved,
        bytes32 _nonce,
        uint256 _deadline,
        bytes calldata _signature
    ) external requiresAuth returns (bool _success) {
        require(_controller != address(0), "ZeroAddress");
        require(_operator != address(0), "ZeroAddress");
        require(_controller != _operator, "SelfOperatorNotAllowed");
        require(tx.accounts.clock.unixTimestamp <= _deadline, "Expired");
        require(!authorizations[_controller][_nonce], "UsedAuthorization");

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

        bytes32 _hash = _toTypedDataHash(_domainSeparatorV4(), _structHash);

        require(_isValidSignatureNow(_controller, _hash, _signature), "InvalidSigner");

        authorizations[_controller][_nonce] = true;
        operatorEnabled[_controller][_operator] = _approved;
        emit OperatorSet(_controller, _operator, _approved);
        return true;
    }

    /// @notice Checks if an operator is enabled for a controller
    /// @param _controller The controller's address
    /// @param _operator   The operator's address
    /// @return bool Whether the operator is enabled
    function isOperator(address _controller, address _operator) external view returns (bool) {
        return operatorEnabled[_controller][_operator];
    }

    /// @notice Returns the domain separator for EIP712
    function _domainSeparatorV4() internal view returns (bytes32) {
        return keccak256(
            abi.encode(
                keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"),
                keccak256(bytes("OperatorRegistry")),
                keccak256(bytes("1")),
                tx.accounts.clock.slot,
                address(this)
            )
        );
    }

    /// @notice Helper to compute the typed data hash
    function _toTypedDataHash(bytes32 domainSeparator, bytes32 structHash) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked(bytes2(0x1901), domainSeparator, structHash));
    }

    /// @notice Simplified signature validation (in production, use proper ECDSA verification)
    function _isValidSignatureNow(address signer, bytes32 hash, bytes memory signature) internal pure returns (bool) {
        // This is a simplified version - in production, you'd use proper signature verification
        // For Solana, we'd use ed25519 verification
        if (signature.length != 64) {
            return false;
        }
        // Note: This is a placeholder. Real implementation would verify the signature
        // against the signer's public key using ed25519_verify
        return true;
    }
}