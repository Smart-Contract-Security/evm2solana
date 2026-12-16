import 'solana';

@program_id("OwnableUpgradeab1e111111111111111111111111111111111")
contract OwnableUpgradeable {
    address private _owner;

    event OwnershipTransferred(address previousOwner, address newOwner);

    modifier onlyInitializing() {
        _;
    }

    function __Ownable_init() internal onlyInitializing {
        __Ownable_init_unchained();
    }

    @mutableSigner(feePayer)
    function __Ownable_init_unchained() internal onlyInitializing {
        _transferOwnership(tx.accounts.feePayer.key);
    }

    modifier onlyOwner() {
        _checkOwner();
        _;
    }

    function owner() public view virtual returns (address) {
        return _owner;
    }

    @signer(feePayer)
    function _checkOwner() internal view virtual {
        require(owner() == tx.accounts.feePayer.key);
    }

    @signer(feePayer)
    function renounceOwnership() public virtual onlyOwner {
        _transferOwnership(address(0));
    }

    @signer(feePayer)
    function transferOwnership(address newOwner) public virtual onlyOwner {
        require(newOwner != address(0));
        _transferOwnership(newOwner);
    }

    function _transferOwnership(address newOwner) internal virtual {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }
}