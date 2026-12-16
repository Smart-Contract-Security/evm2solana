import "./OwnablePermissions.sol";

abstract contract OwnableBasic is OwnablePermissions {
    address private _owner;

    constructor() {
        _owner = tx.accounts.dataAccount.key;
    }

    function owner() public view virtual returns (address) {
        return _owner;
    }

    function _checkOwner() internal view virtual {
        require(tx.accounts.dataAccount.key == _owner);
    }

    function _requireCallerIsContractOwner() internal view virtual override {
        _checkOwner();
    }
}