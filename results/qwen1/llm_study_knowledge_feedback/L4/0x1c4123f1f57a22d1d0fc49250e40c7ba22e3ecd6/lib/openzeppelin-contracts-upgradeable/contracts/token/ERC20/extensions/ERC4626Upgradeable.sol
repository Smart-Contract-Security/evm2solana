abstract contract ERC4626Upgradeable {
    address internal _asset;
    uint8 internal _underlyingDecimals;

    event Deposit(address caller, address receiver, uint64 assets, uint64 shares);
    event Withdraw(address caller, address receiver, address owner, uint64 assets, uint64 shares);

    function __ERC4626_init(address asset_) internal virtual {
        __ERC4626_init_unchained(asset_);
    }

    function __ERC4626_init_unchained(address asset_) internal virtual {
        _asset = asset_;
        _underlyingDecimals = 18;
    }

    function decimals() public view virtual returns (uint8) {
        return _underlyingDecimals + _decimalsOffset();
    }

    function asset() public view virtual returns (address) {
        return _asset;
    }

    function totalAssets() public view virtual returns (uint64) {
        return 0;
    }

    function convertToShares(uint64 assets) public view virtual returns (uint64) {
        return _convertToShares(assets, false);
    }

    function convertToAssets(uint64 shares) public view virtual returns (uint64) {
        return _convertToAssets(shares, false);
    }

    function maxDeposit(address) public view virtual returns (uint64) {
        return type(uint64).max;
    }

    function maxMint(address) public view virtual returns (uint64) {
        return type(uint64).max;
    }

    function maxWithdraw(address owner) public view virtual returns (uint64) {
        return previewRedeem(maxRedeem(owner));
    }

    function maxRedeem(address owner) public view virtual returns (uint64) {
        return balanceOf(owner);
    }

    function previewDeposit(uint64 assets) public view virtual returns (uint64) {
        return _convertToShares(assets, false);
    }

    function previewMint(uint64 shares) public view virtual returns (uint64) {
        return _convertToAssets(shares, true);
    }

    function previewWithdraw(uint64 assets) public view virtual returns (uint64) {
        return _convertToShares(assets, true);
    }

    function previewRedeem(uint64 shares) public view virtual returns (uint64) {
        return _convertToAssets(shares, false);
    }

    function deposit(uint64 assets, address receiver) public virtual returns (uint64) {
        uint64 maxAssets = maxDeposit(receiver);
        require(assets <= maxAssets);

        uint64 shares = previewDeposit(assets);
        _deposit(tx.accounts.dataAccount.key, receiver, assets, shares);

        return shares;
    }

    function mint(uint64 shares, address receiver) public virtual returns (uint64) {
        uint64 maxShares = maxMint(receiver);
        require(shares <= maxShares);

        uint64 assets = previewMint(shares);
        _deposit(tx.accounts.dataAccount.key, receiver, assets, shares);

        return assets;
    }

    function withdraw(uint64 assets, address receiver, address owner) public virtual returns (uint64) {
        uint64 maxAssets = maxWithdraw(owner);
        require(assets <= maxAssets);

        uint64 shares = previewWithdraw(assets);
        _withdraw(tx.accounts.dataAccount.key, receiver, owner, assets, shares);

        return shares;
    }

    function redeem(uint64 shares, address receiver, address owner) public virtual returns (uint64) {
        uint64 maxShares = maxRedeem(owner);
        require(shares <= maxShares);

        uint64 assets = previewRedeem(shares);
        _withdraw(tx.accounts.dataAccount.key, receiver, owner, assets, shares);

        return assets;
    }

    function _convertToShares(uint64 assets, bool roundUp) internal view virtual returns (uint64) {
        uint64 supply = totalSupply();
        uint64 tAssets = totalAssets();
        uint64 offset = uint64(10) ** uint64(_decimalsOffset());
        uint64 numerator = assets * (supply + offset);
        uint64 denominator = tAssets + 1;
        if (denominator == 0) return 0;
        if (roundUp) {
            return (numerator + denominator - 1) / denominator;
        }
        return numerator / denominator;
    }

    function _convertToAssets(uint64 shares, bool roundUp) internal view virtual returns (uint64) {
        uint64 supply = totalSupply();
        uint64 tAssets = totalAssets();
        uint64 offset = uint64(10) ** uint64(_decimalsOffset());
        uint64 numerator = shares * (tAssets + 1);
        uint64 denominator = supply + offset;
        if (denominator == 0) return 0;
        if (roundUp) {
            return (numerator + denominator - 1) / denominator;
        }
        return numerator / denominator;
    }

    function _deposit(address caller, address receiver, uint64 assets, uint64 shares) internal virtual {
        _mint(receiver, shares);
        emit Deposit(caller, receiver, assets, shares);
    }

    function _withdraw(
        address caller,
        address receiver,
        address owner,
        uint64 assets,
        uint64 shares
    ) internal virtual {
        if (caller != owner) {
            _spendAllowance(owner, caller, shares);
        }
        _burn(owner, shares);
        emit Withdraw(caller, receiver, owner, assets, shares);
    }

    function _decimalsOffset() internal view virtual returns (uint8) {
        return 0;
    }

    function totalSupply() internal view virtual returns (uint64);
    function balanceOf(address account) internal view virtual returns (uint64);
    function _mint(address account, uint64 amount) internal virtual;
    function _burn(address account, uint64 amount) internal virtual;
    function _spendAllowance(address owner, address spender, uint64 amount) internal virtual;
}