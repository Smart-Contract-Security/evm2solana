// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.0;

interface Authority {
    function canCall(address user, address target, bytes4 functionSig) external view returns (bool);
}

abstract contract Auth {
    @account(1)
    address public owner;
    @account(2)
    address public authorityAddr;

    constructor(address _owner, address _authority) {
        owner = _owner;
        authorityAddr = _authority;
    }

    modifier requiresAuth() {
        bytes4 sig;
        if (msg.data.length >= 4) {
            sig = bytes4(uint32(msg.data[0]) << 24 | uint32(msg.data[1]) << 16 | uint32(msg.data[2]) << 8 | uint32(msg.data[3]));
        }
        require(isAuthorized(tx.accounts[0], sig));
        _;
    }

    function isAuthorized(address user, bytes4 functionSig) internal view returns (bool) {
        if (user == owner) return true;
        if (authorityAddr != address(0)) {
            Authority auth = Authority(authorityAddr);
            return auth.canCall(user, address(this), functionSig);
        }
        return false;
    }
}

interface IERC7540Operator {
    event OperatorSet(address indexed controller, address indexed operator, bool approved);
    function setOperator(address _operator, bool _approved) external returns (bool _success);
    function isOperator(address _controller, address _operator) external view returns (bool);
}

@program_id("OperatorRegistry11111111111111111111111111111111")
contract OperatorRegistry is Auth, IERC7540Operator {
    mapping(address => mapping(address => bool)) internal operatorEnabled;
    mapping(address => mapping(bytes32 => bool)) authorizations;

    bytes32 private DOMAIN_SEPARATOR;
    bytes32 private constant TYPE_HASH = keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)");
    bytes32 private constant NAME_HASH = keccak256("OperatorRegistry");
    bytes32 private constant VERSION_HASH = keccak256("1");
    bytes32 private constant AUTHORIZE_OPERATOR_TYPEHASH = keccak256("AuthorizeOperator(address controller,address operator,bool approved,bytes32 nonce,uint256 deadline)");

    constructor(address _owner, address _authority) Auth(_owner, _authority) {
        require(_owner != address(0));
        uint64 chainId = 0;
        DOMAIN_SEPARATOR = keccak256(
            abi.encode(
                TYPE_HASH,
                NAME_HASH,
                VERSION_HASH,
                chainId,
                address(this)
            )
        );
    }

    @mutableSigner(0)
    function setOperator(address _operator, bool _approved) external override requiresAuth returns (bool _success) {
        require(_operator != address(0));
        require(tx.accounts[0] != _operator);

        operatorEnabled[tx.accounts[0]][_operator] = _approved;
        _success = true;

        emit OperatorSet(tx.accounts[0], _operator, _approved);
    }

    @mutableSigner(0)
    function authorizeOperator(
        address _controller,
        address _operator,
        bool _approved,
        bytes32 _nonce,
        uint256 _deadline,
        bytes calldata _signature
    ) external requiresAuth returns (bool _success) {
        require(_controller != address(0));
        require(_operator != address(0));
        require(_controller != _operator);
        require(block.timestamp <= _deadline);
        require(!authorizations[_controller][_nonce]);

        bytes32 _structHash = keccak256(
            abi.encode(
                AUTHORIZE_OPERATOR_TYPEHASH,
                _controller,
                _operator,
                _approved,
                _nonce,
                _deadline
            )
        );

        bytes32 _hash = keccak256(abi.encodePacked("\x19\x01", DOMAIN_SEPARATOR, _structHash));

        require(isValidSignatureNow(_controller, _hash, _signature));

        authorizations[_controller][_nonce] = true;
        operatorEnabled[_controller][_operator] = _approved;
        emit OperatorSet(_controller, _operator, _approved);
        return true;
    }

    function isOperator(address _controller, address _operator) external view override returns (bool) {
        return operatorEnabled[_controller][_operator];
    }

    function isValidSignatureNow(address signer, bytes32 hash, bytes calldata signature) internal view returns (bool) {
        if (signature.length != 65) {
            return false;
        }

        bytes32 r;
        bytes32 s;
        uint8 v;
        assembly {
            r := calldataload(signature.offset)
            s := calldataload(add(signature.offset, 32))
            v := byte(0, calldataload(add(signature.offset, 64)))
        }

        if (v < 27) {
            v += 27;
        }

        if (v != 27 && v != 28) {
            return false;
        }

        // ecrecover is not available on Solana via Solang.
        // Signature verification must be handled via Solana native programs or CPIs.
        return false;
    }
}