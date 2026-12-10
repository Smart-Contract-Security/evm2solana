// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.0;

interface Authority {
    function canCall(address user, address target, bytes4 functionSig) external view returns (bool);
}

abstract contract Auth {
    address public owner;
    Authority public authority;

    constructor(address _owner, Authority _authority) {
        owner = _owner;
        authority = _authority;
    }

    modifier requiresAuth() {
        require(isAuthorized(msg.sender, msg.sig), "Unauthorized");
        _;
    }

    function isAuthorized(address user, bytes4 functionSig) internal view returns (bool) {
        if (user == owner) return true;
        if (address(authority) != address(0)) {
            return authority.canCall(user, address(this), functionSig);
        }
        return false;
    }
}

library Errors {
    error ZeroAddress();
    error ERC7540SelfOperatorNotAllowed();
    error ERC7540Expired();
    error ERC7540UsedAuthorization();
    error ERC7540InvalidSigner();
}

interface IERC7540Operator {
    event OperatorSet(address indexed controller, address indexed operator, bool approved);
    function setOperator(address _operator, bool _approved) external returns (bool _success);
    function isOperator(address _controller, address _operator) external view returns (bool);
}

contract EIP712 {
    bytes32 private constant TYPE_HASH = keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)");
    bytes32 private immutable _hashedName;
    bytes32 private immutable _hashedVersion;

    constructor(string memory name, string memory version) {
        _hashedName = keccak256(bytes(name));
        _hashedVersion = keccak256(bytes(version));
    }

    function _domainSeparatorV4() internal view returns (bytes32) {
        return keccak256(abi.encode(TYPE_HASH, _hashedName, _hashedVersion, block.chainid, address(this)));
    }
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

/// @title  OperatorRegistry
/// @notice Global operator registry for ERC7540 operator approvals.
/// @dev    Stores controller => operator approvals and emits IERC7540 OperatorSet events.
@program_id("11111111111111111111111111111111")
contract OperatorRegistry is Auth, EIP712, IERC7540Operator {
    mapping(address => mapping(address => bool)) internal operatorEnabled;
    mapping(address => mapping(bytes32 => bool)) authorizations;

    /// @param _owner     Owner address for access-controlled operations
    /// @param _authority Authority contract used by Solmate Auth
    constructor(address _owner, Authority _authority) Auth(_owner, _authority) EIP712("OperatorRegistry", "1") {
        if (_owner == address(0)) revert Errors.ZeroAddress();
    }

    /// @inheritdoc IERC7540Operator
    function setOperator(address _operator, bool _approved) external override requiresAuth returns (bool _success) {
        if (_operator == address(0)) {
            revert Errors.ZeroAddress();
        }
        if (msg.sender == _operator) {
            revert Errors.ERC7540SelfOperatorNotAllowed();
        }

        operatorEnabled[msg.sender][_operator] = _approved;
        _success = true;

        emit OperatorSet(msg.sender, _operator, _approved);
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
        if (_controller == address(0)) revert Errors.ZeroAddress();
        if (_operator == address(0)) revert Errors.ZeroAddress();
        if (_controller == _operator) {
            revert Errors.ERC7540SelfOperatorNotAllowed();
        }
        if (block.timestamp > _deadline) {
            revert Errors.ERC7540Expired();
        }
        if (authorizations[_controller][_nonce]) {
            revert Errors.ERC7540UsedAuthorization();
        }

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

        bytes32 _hash = MessageHashUtils.toTypedDataHash(_domainSeparatorV4(), _structHash);

        if (!SignatureChecker.isValidSignatureNow(_controller, _hash, _signature)) {
            revert Errors.ERC7540InvalidSigner();
        }

        authorizations[_controller][_nonce] = true;
        operatorEnabled[_controller][_operator] = _approved;
        emit OperatorSet(_controller, _operator, _approved);
        return true;
    }

    /// @inheritdoc IERC7540Operator
    function isOperator(address _controller, address _operator) external view override returns (bool) {
        return operatorEnabled[_controller][_operator];
    }
}