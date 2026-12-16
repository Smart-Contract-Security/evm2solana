contract NestVaultOperatorLogic {
    event OperatorSet(address controller, address operator, bool approved);

    mapping(address => mapping(address => bool)) public isVaultOperator;
    mapping(address => mapping(bytes32 => bool)) public authorizations;

    function executeSetOperator(
        address _operator,
        bool _approved,
        address _caller
    ) external returns (bool _success) {
        isVaultOperator[_caller][_operator] = _approved;
        emit OperatorSet(_caller, _operator, _approved);
        return true;
    }

    function executeAuthorizeOperator(
        address _controller,
        address _operator,
        bool _approved,
        bytes32 _nonce,
        uint64 _deadline,
        bytes memory _signature,
        bytes32 _domainSeparator
    ) external returns (bool _success) {
        require(authorizations[_controller][_nonce] == false, "already authorized");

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

        bytes32 _hash = keccak256(abi.encodePacked("\x19\x01", _domainSeparator, _structHash));

        authorizations[_controller][_nonce] = true;
        isVaultOperator[_controller][_operator] = _approved;
        emit OperatorSet(_controller, _operator, _approved);
        return true;
    }
}