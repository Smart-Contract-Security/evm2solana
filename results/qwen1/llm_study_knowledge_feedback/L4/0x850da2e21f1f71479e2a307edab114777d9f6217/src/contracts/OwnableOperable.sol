// SPDX-License-Identifier: MIT

@program_id("Ownab1eOperab1e1111111111111111111111111111")
contract OwnableOperable {
    address private _owner;
    /// @notice The account that can request and claim withdrawals.
    address public operator;

    uint64[49] private _gap;

    event OperatorChanged(address newAdmin);

    @payer(payer)
    @space(2048)
    constructor(address _operator) {
        _owner = tx.accounts.payer.key;
        _setOperator(_operator);
    }

    function _initOwnableOperable(address _operator) internal {
        _setOperator(_operator);
    }

    /// @notice Set the account that can request and claim withdrawals.
    /// @param newOperator The address of the new operator.
    @account(payer, writable, signer)
    function setOperator(address newOperator) external {
        require(tx.accounts.payer.key == _owner);
        _setOperator(newOperator);
    }

    function _setOperator(address newOperator) internal {
        operator = newOperator;

        emit OperatorChanged(newOperator);
    }

    modifier onlyOperatorOrOwner() {
        require(tx.accounts.payer.key == operator || tx.accounts.payer.key == _owner);
        _;
    }
}