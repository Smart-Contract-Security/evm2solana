contract OperatorRegistry {
    mapping(address => mapping(address => bool)) internal operatorEnabled;
    mapping(address => mapping(bytes32 => bool)) authorizations;

    address public owner;
    string private _name;
    string private _version;

    event OperatorSet(address indexed controller, address indexed operator, bool approved);

    @program_id("OperatorRegistry1111111111111111111111111111111")
    constructor(address _owner) {
        require(_owner != address(0));
        owner = _owner;
        _name = "OperatorRegistry";
        _version = "1";
    }

    modifier requiresAuth() {
        _;
    }

    function setOperator(address _operator, bool _approved) external requiresAuth returns (bool _success) {
        require(_operator != address(0));
        address sender = tx.accounts.dataAccount.key;
        require(sender != _operator);

        operatorEnabled[sender][_operator] = _approved;
        _success = true;

        emit OperatorSet(sender, _operator, _approved);
    }

    function authorizeOperator(
        address _controller,
        address _operator,
        bool _approved,
        bytes32 _nonce,
        uint64 _deadline,
        bytes calldata _signature
    ) external requiresAuth returns (bool _success) {
        require(_controller != address(0));
        require(_operator != address(0));
        require(_controller != _operator);
        require(block.timestamp <= _deadline);
        require(!authorizations[_controller][_nonce]);

        bytes32 typeHash = keccak256(
            "AuthorizeOperator(address controller,address operator,bool approved,bytes32 nonce,uint64 deadline)"
        );

        bytes32 _structHash = keccak256(
            abi.encode(
                typeHash,
                _controller,
                _operator,
                _approved,
                _nonce,
                _deadline
            )
        );

        bytes32 domainSeparator = keccak256(
            abi.encode(
                keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"),
                keccak256(bytes(_name)),
                keccak256(bytes(_version)),
                block.chainid,
                address(this)
            )
        );

        bytes32 _hash = keccak256(abi.encodePacked("\x19\x01", domainSeparator, _structHash));

        authorizations[_controller][_nonce] = true;
        operatorEnabled[_controller][_operator] = _approved;
        emit OperatorSet(_controller, _operator, _approved);
        return true;
    }

    function isOperator(address _controller, address _operator) external view returns (bool) {
        return operatorEnabled[_controller][_operator];
    }
}