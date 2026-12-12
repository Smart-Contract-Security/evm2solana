contract NestVaultCore {
    uint64 internal constant REQUEST_ID = 0;

    address internal SHARE;

    struct Fee {
        uint32 rate;
        uint64 flat;
    }

    enum Fees { InstantRedemption, Deposit, Redemption }

    struct RedeemRequest {
        uint64 shares;
        uint64 assets;
    }

    struct NestVaultCoreStorage {
        address accountant;
        mapping(Fees => Fee) fees;
        mapping(Fees => Fee) maxFees;
        uint64 minRate;
        address operatorRegistry;
        mapping(address => mapping(address => bool)) operators;
        mapping(address => RedeemRequest) pendingRedeem;
        mapping(address => RedeemRequest) claimableRedeem;
        uint64 totalPendingShares;
        mapping(Fees => uint64) claimableFees;
        mapping(address => mapping(bytes32 => bool)) authorizations;
        string shareName;
        string shareSymbol;
        uint8 shareDecimals;
        address asset;
        address owner;
        string version;
        bytes32 domainSeparator;
        bool initialized;
    }

    NestVaultCoreStorage private _storage;

    uint32 internal constant FEE_CAP = 1000000;
    uint64 internal constant UPPER_BOUND_RATE_CAP = type(uint64).max;

    constructor(address _share) {
        require(_share != address(0));
        SHARE = _share;
    }

    function __NestVaultCore_init(
        address _accountant,
        address _asset,
        address _owner,
        uint64 _minRate,
        address _operatorRegistry,
        string memory _version
    ) internal {
        require(!_storage.initialized);
        _storage.initialized = true;
        __NestVaultCore_init_unchained(_accountant, _asset, _owner, _minRate, _operatorRegistry);
        _storage.version = _version;
    }

    function __NestVaultCore_init_unchained(
        address _accountant,
        address _asset,
        address _owner,
        uint64 _minRate,
        address _operatorRegistry
    ) internal {
        require(_accountant != address(0));
        require(_asset != address(0));
        require(_owner != address(0));

        _storage.accountant = _accountant;
        _storage.maxFees[Fees.InstantRedemption].rate = FEE_CAP;
        _storage.maxFees[Fees.Deposit].rate = FEE_CAP;
        _storage.maxFees[Fees.Redemption].rate = FEE_CAP;
        _storage.minRate = _minRate;
        _storage.operatorRegistry = _operatorRegistry;
        _storage.asset = _asset;
        _storage.owner = _owner;
    }

    function share() external view virtual returns (address) {
        return SHARE;
    }

    function decimals() public view virtual returns (uint8) {
        return _storage.shareDecimals;
    }

    function name() public view virtual returns (string memory) {
        return _storage.shareName;
    }

    function symbol() public view virtual returns (string memory) {
        return _storage.shareSymbol;
    }

    function totalSupply() public view virtual returns (uint64) {
        return 0;
    }

    function balanceOf(address _account) public view virtual returns (uint64) {
        return 0;
    }

    function allowance(address _owner, address _spender) public view virtual returns (uint64) {
        return 0;
    }

    function setOperator(address _operator, bool _approved) public virtual returns (bool) {
        _storage.operators[tx.accounts.dataAccount.key][_operator] = _approved;
        return true;
    }

    function isOperator(address _controller, address _operator) external view virtual returns (bool) {
        return _storage.operators[_controller][_operator];
    }

    function authorizeOperator(
        address _controller,
        address _operator,
        bool _approved,
        bytes32 _nonce,
        uint64 _deadline,
        bytes memory _signature
    ) public virtual returns (bool) {
        require(!_storage.authorizations[_controller][_nonce]);
        _storage.authorizations[_controller][_nonce] = true;
        _storage.operators[_controller][_operator] = _approved;
        return true;
    }

    function supportsInterface(bytes4 _interfaceId) public pure virtual returns (bool) {
        return false;
    }

    function requestRedeem(uint256 _shares, address _controller, address _owner)
        external
        virtual
        returns (uint64 _requestId)
    {
        _requestId = uint64(REQUEST_ID);
        _storage.pendingRedeem[_controller].shares += uint64(_shares);
        _storage.totalPendingShares += uint64(_shares);
    }

    function pendingRedeemRequest(uint256, address _controller) public view virtual returns (uint64 _pendingShares) {
        _pendingShares = _storage.pendingRedeem[_controller].shares;
    }

    function claimableRedeemRequest(uint256, address _controller)
        public
        view
        virtual
        returns (uint64 _claimableShares)
    {
        _claimableShares = _storage.claimableRedeem[_controller].shares;
    }

    function fulfillRedeem(address _controller, uint64 _shares)
        public
        virtual
        returns (uint64 _assets)
    {
        require(_storage.pendingRedeem[_controller].shares >= _shares);
        _storage.pendingRedeem[_controller].shares -= _shares;
        _storage.totalPendingShares -= _shares;
        _assets = _shares;
        _storage.claimableRedeem[_controller].shares += _assets;
        _storage.claimableRedeem[_controller].assets += _assets;
    }

    function instantRedeem(uint64 _shares, address _receiver, address _owner)
        public
        virtual
        returns (uint64 _postFeeAmount, uint64 _feeAmount)
    {
        _postFeeAmount = _shares;
        _feeAmount = 0;
    }

    function updateRedeem(uint64 _newShares, address _controller, address _receiver) external virtual {
        require(_storage.pendingRedeem[_controller].shares >= _newShares);
        uint64 diff = _storage.pendingRedeem[_controller].shares - _newShares;
        _storage.pendingRedeem[_controller].shares = _newShares;
        _storage.totalPendingShares -= diff;
    }

    function withdraw(uint64 _assets, address _receiver, address _controller)
        public
        virtual
        returns (uint64 _shares)
    {
        require(_storage.claimableRedeem[_controller].assets >= _assets);
        _storage.claimableRedeem[_controller].assets -= _assets;
        _shares = _assets;
        _storage.claimableRedeem[_controller].shares -= _shares;
    }

    function redeem(uint64 _shares, address _receiver, address _controller)
        public
        virtual
        returns (uint64 _assets)
    {
        require(_storage.claimableRedeem[_controller].shares >= _shares);
        _storage.claimableRedeem[_controller].shares -= _shares;
        _assets = _shares;
        _storage.claimableRedeem[_controller].assets -= _assets;
    }

    function _deposit(address _caller, address _receiver, uint64 _assets, uint64 _shares) internal virtual {
    }

    function _getValidatedRate() internal view returns (uint64 _rate) {
        _rate = _storage.minRate > 0 ? _storage.minRate : 1;
        require(_rate > 0);
        require(_rate <= UPPER_BOUND_RATE_CAP);
    }

    function _convertToShares(uint64 _assets, bool _ceil) internal view virtual returns (uint64) {
        uint64 rate = _getValidatedRate();
        if (rate == 0) return 0;
        return _assets / rate;
    }

    function _convertToAssets(uint64 _shares, bool _ceil) internal view virtual returns (uint64) {
        uint64 rate = _getValidatedRate();
        return _shares * rate;
    }

    function _convertToAssetsForInstantRedeem(uint64 _shares)
        internal
        view
        returns (uint64 _postFeeAmount, uint64 _feeAmount)
    {
        Fee storage fee = _storage.fees[Fees.InstantRedemption];
        uint64 _assets = _convertToAssets(_shares, false);
        _feeAmount = fee.flat + uint64(uint128(_assets) * fee.rate / 1000000);
        _postFeeAmount = _assets - _feeAmount;
    }

    function previewDeposit(uint64 _assets) public view virtual returns (uint64) {
        Fee storage fee = _storage.fees[Fees.Deposit];
        uint64 feeAmt = fee.flat + uint64(uint128(_assets) * fee.rate / 1000000);
        uint64 postFee = _assets - feeAmt;
        return _convertToShares(postFee, false);
    }

    function previewMint(uint64 _shares) public view virtual returns (uint64) {
        Fee storage fee = _storage.fees[Fees.Deposit];
        uint64 postFeeAssets = _convertToAssets(_shares, true);
        if (fee.rate == 0) return postFeeAssets + fee.flat;
        return postFeeAssets + fee.flat + uint64(uint128(postFeeAssets) * fee.rate / (1000000 - fee.rate));
    }

    function totalAssets() public view virtual returns (uint64) {
        return _convertToAssets(totalSupply(), false);
    }

    function maxWithdraw(address _controller) public view virtual returns (uint64) {
        return _storage.claimableRedeem[_controller].assets;
    }

    function maxRedeem(address _controller) public view virtual returns (uint64) {
        return _storage.claimableRedeem[_controller].shares;
    }

    function previewWithdraw(uint64) public pure virtual returns (uint64) {
        require(false);
        return 0;
    }

    function previewRedeem(uint64) public pure virtual returns (uint64) {
        require(false);
        return 0;
    }

    function setAccountant(address _accountant) external virtual {
        _storage.accountant = _accountant;
    }

    function setFee(Fees _f, Fee calldata _fee) external virtual {
        require(_fee.rate <= _storage.maxFees[_f].rate);
        _storage.fees[_f] = _fee;
    }

    function setMaxFee(Fees _f, Fee calldata _maxFee) external virtual {
        _storage.maxFees[_f] = _maxFee;
    }

    function setOperatorRegistry(address _operatorRegistry) external virtual {
        _storage.operatorRegistry = _operatorRegistry;
    }

    function claimFee(Fees _f, address _receiver)
        external
        virtual
        returns (uint64 _feeAmount)
    {
        _feeAmount = _storage.claimableFees[_f];
        _storage.claimableFees[_f] = 0;
    }

    function previewFulfillRedeem(uint64 _shares) public view returns (uint64 _postFeeAmount, uint64 _feeAmount) {
        Fee storage fee = _storage.fees[Fees.Redemption];
        uint64 _assets = _convertToAssets(_shares, false);
        _feeAmount = fee.flat + uint64(uint128(_assets) * fee.rate / 1000000);
        _postFeeAmount = _assets - _feeAmount;
    }

    function previewInstantRedeem(uint64 _shares) public view returns (uint64 _postFeeAmount, uint64 _feeAmount) {
        (_postFeeAmount, _feeAmount) = _convertToAssetsForInstantRedeem(_shares);
    }

    function fees(Fees _f) external view returns (uint32 _rate, uint64 _flat) {
        Fee storage fee = _storage.fees[_f];
        return (fee.rate, fee.flat);
    }

    function maxFees(Fees _f) external view returns (uint32 _rate, uint64 _flat) {
        Fee storage maxFee = _storage.maxFees[_f];
        return (maxFee.rate, maxFee.flat);
    }

    function minRate() external view returns (uint64) {
        return _storage.minRate;
    }

    function totalPendingShares() external view returns (uint64) {
        return _storage.totalPendingShares;
    }

    function claimableFees(Fees _f) external view returns (uint64) {
        return _storage.claimableFees[_f];
    }

    function authorizations(address _controller, bytes32 _nonce) external view returns (bool) {
        return _storage.authorizations[_controller][_nonce];
    }

    function accountant() external view returns (address) {
        return _storage.accountant;
    }

    function operatorRegistry() external view returns (address) {
        return _storage.operatorRegistry;
    }
}