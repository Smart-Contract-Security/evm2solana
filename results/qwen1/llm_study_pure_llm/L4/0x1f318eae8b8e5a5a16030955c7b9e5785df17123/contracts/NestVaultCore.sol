// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.0;

interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

interface IERC20Metadata is IERC20 {
    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function decimals() external view returns (uint8);
}

interface IERC165 {
    function supportsInterface(bytes4 interfaceId) external view returns (bool);
}

interface IERC7540Operator {
    function setOperator(address operator, bool approved) external returns (bool);
    function isOperator(address controller, address operator) external view returns (bool);
}

interface IERC7540Redeem {
    function requestRedeem(uint256 shares, address controller, address owner) external returns (uint256 requestId);
    function pendingRedeemRequest(uint256 requestId, address controller) external view returns (uint256 pendingShares);
    function claimableRedeemRequest(uint256 requestId, address controller) external view returns (uint256 claimableShares);
}

interface IERC7575 {
    function share() external view returns (address);
}

library Math {
    enum Rounding { Floor, Ceil }
}

library Errors {
    error ZeroAddress();
    error InvalidRate();
    error RateOutOfBounds();
    error ERC7540AsyncFlow();
    error OnlyCallableByNestShare();
}

contract NestHubAccountant {
    function getRateInQuoteSafe(IERC20 asset) public view returns (uint256) { return 0; }
}

contract NestShareOFT is IERC20Metadata {
    function name() public view override returns (string memory) { return ""; }
    function symbol() public view override returns (string memory) { return ""; }
    function decimals() public view override returns (uint8) { return 18; }
    function totalSupply() public view override returns (uint256) { return 0; }
    function balanceOf(address) public view override returns (uint256) { return 0; }
    function transfer(address, uint256) public override returns (bool) { return false; }
    function allowance(address, address) public view override returns (uint256) { return 0; }
    function approve(address, uint256) public override returns (bool) { return false; }
    function transferFrom(address, address, uint256) public override returns (bool) { return false; }
}

contract OperatorRegistry {}

contract Authority {}

library NestVaultCoreTypes {
    uint32 internal constant FEE_CAP = 1000000;
    uint256 internal constant UPPER_BOUND_RATE_CAP = type(uint256).max;

    enum Fees { InstantRedemption, Deposit, Redemption }

    struct Fee {
        uint32 rate;
        uint256 flat;
    }

    struct RedeemRequest {
        uint256 shares;
        uint256 assets;
    }

    struct NestVaultCoreStorage {
        NestHubAccountant accountant;
        mapping(NestVaultCoreTypes.Fees => Fee) fees;
        mapping(NestVaultCoreTypes.Fees => Fee) maxFees;
        uint256 minRate;
        OperatorRegistry operatorRegistry;
        mapping(address => mapping(address => bool)) operators;
        mapping(address => RedeemRequest) pendingRedeem;
        mapping(address => RedeemRequest) claimableRedeem;
        uint256 totalPendingShares;
        mapping(NestVaultCoreTypes.Fees => uint256) claimableFees;
        mapping(address => mapping(bytes32 => bool)) authorizations;
    }

    function executeSetOperatorRegistry(NestVaultCoreStorage storage self, address registry) internal {
        self.operatorRegistry = OperatorRegistry(registry);
    }
}

library NestVaultOperatorLogic {
    using NestVaultCoreTypes for NestVaultCoreTypes.NestVaultCoreStorage;

    function executeSetOperator(
        NestVaultCoreTypes.NestVaultCoreStorage storage self,
        address operator,
        bool approved,
        address sender
    ) internal returns (bool) {
        self.operators[sender][operator] = approved;
        return true;
    }

    function isOperator(
        NestVaultCoreTypes.NestVaultCoreStorage storage self,
        address controller,
        address operator
    ) internal view returns (bool) {
        return self.operators[controller][operator];
    }

    function executeAuthorizeOperator(
        NestVaultCoreTypes.NestVaultCoreStorage storage self,
        address controller,
        address operator,
        bool approved,
        bytes32 nonce,
        uint256 deadline,
        bytes memory signature,
        bytes32 domainSeparator
    ) internal returns (bool) {
        if (block.timestamp > deadline) revert("expired");
        if (self.authorizations[controller][nonce]) revert("used");
        self.authorizations[controller][nonce] = true;
        self.operators[controller][operator] = approved;
        return true;
    }
}

library NestVaultRedeemLogic {
    using NestVaultCoreTypes for NestVaultCoreTypes.NestVaultCoreStorage;

    function executeRequestRedeem(
        NestVaultCoreTypes.NestVaultCoreStorage storage self,
        uint256 shares,
        address controller,
        address owner,
        address sender,
        IERC20 shareToken
    ) internal returns (uint256) {
        self.pendingRedeem[controller].shares += shares;
        self.totalPendingShares += shares;
        return 0;
    }

    function executeFulfillRedeem(
        NestVaultCoreTypes.NestVaultCoreStorage storage self,
        address controller,
        uint256 shares,
        NestShareOFT shareToken,
        IERC20 assetToken,
        uint256 rate
    ) internal returns (uint256) {
        self.pendingRedeem[controller].shares -= shares;
        self.totalPendingShares -= shares;
        uint256 assets = (shares * rate) / 1e18;
        self.claimableRedeem[controller].assets += assets;
        self.claimableRedeem[controller].shares += shares;
        return assets;
    }

    function executeInstantRedeem(
        NestVaultCoreTypes.NestVaultCoreStorage storage self,
        uint256 shares,
        address receiver,
        address owner,
        address sender,
        NestShareOFT shareToken,
        IERC20 assetToken,
        uint256 rate
    ) internal returns (uint256 postFeeAmount, uint256 feeAmount) {
        uint256 assets = (shares * rate) / 1e18;
        NestVaultCoreTypes.Fee storage fee = self.fees[NestVaultCoreTypes.Fees.InstantRedemption];
        feeAmount = (assets * fee.rate) / 1e6 + fee.flat;
        postFeeAmount = assets - feeAmount;
        self.claimableFees[NestVaultCoreTypes.Fees.InstantRedemption] += feeAmount;
        assetToken.transfer(receiver, postFeeAmount);
    }

    function executeUpdateRedeem(
        NestVaultCoreTypes.NestVaultCoreStorage storage self,
        uint256 newShares,
        address controller,
        address receiver,
        address sender,
        IERC20 shareToken
    ) internal {
        uint256 currentShares = self.pendingRedeem[controller].shares;
        require(newShares <= currentShares, "too many");
        uint256 diff = currentShares - newShares;
        self.pendingRedeem[controller].shares = newShares;
        self.totalPendingShares -= diff;
        shareToken.transfer(receiver, diff);
    }

    function executeWithdraw(
        NestVaultCoreTypes.NestVaultCoreStorage storage self,
        uint256 assets,
        address receiver,
        address controller,
        address sender,
        IERC20 assetToken
    ) internal returns (uint256) {
        require(self.claimableRedeem[controller].assets >= assets, "insufficient");
        self.claimableRedeem[controller].assets -= assets;
        assetToken.transfer(receiver, assets);
        return assets;
    }

    function executeRedeem(
        NestVaultCoreTypes.NestVaultCoreStorage storage self,
        uint256 shares,
        address receiver,
        address controller,
        address sender,
        IERC20 assetToken
    ) internal returns (uint256) {
        require(self.claimableRedeem[controller].shares >= shares, "insufficient");
        self.claimableRedeem[controller].shares -= shares;
        uint256 assets = self.claimableRedeem[controller].assets;
        self.claimableRedeem[controller].assets = 0;
        assetToken.transfer(receiver, assets);
        return assets;
    }
}

library NestVaultDepositLogic {
    using NestVaultCoreTypes for NestVaultCoreTypes.NestVaultCoreStorage;

    function executeDeposit(
        NestVaultCoreTypes.NestVaultCoreStorage storage self,
        address caller,
        address receiver,
        uint256 assets,
        uint256 shares,
        NestShareOFT shareToken,
        IERC20 assetToken,
        bool authorized
    ) internal {
        assetToken.transferFrom(caller, address(this), assets);
    }
}

library NestVaultAdminLogic {
    using NestVaultCoreTypes for NestVaultCoreTypes.NestVaultCoreStorage;

    function executeSetAccountant(
        NestVaultCoreTypes.NestVaultCoreStorage storage self,
        address accountant,
        IERC20 asset
    ) internal {
        if (accountant == address(0)) revert Errors.ZeroAddress();
        self.accountant = NestHubAccountant(accountant);
    }

    function executeSetFee(
        NestVaultCoreTypes.NestVaultCoreStorage storage self,
        NestVaultCoreTypes.Fees f,
        NestVaultCoreTypes.Fee calldata fee
    ) internal {
        require(fee.rate <= self.maxFees[f].rate, "rate too high");
        require(fee.flat <= self.maxFees[f].flat, "flat too high");
        self.fees[f] = fee;
    }

    function executeSetMaxFee(
        NestVaultCoreTypes.NestVaultCoreStorage storage self,
        NestVaultCoreTypes.Fees f,
        NestVaultCoreTypes.Fee calldata maxFee
    ) internal {
        require(maxFee.rate >= self.fees[f].rate, "below active");
        require(maxFee.flat >= self.fees[f].flat, "below active");
        self.maxFees[f] = maxFee;
    }

    function executeClaimFee(
        NestVaultCoreTypes.NestVaultCoreStorage storage self,
        NestVaultCoreTypes.Fees f,
        address receiver,
        IERC20 asset
    ) internal returns (uint256) {
        uint256 amount = self.claimableFees[f];
        self.claimableFees[f] = 0;
        asset.transfer(receiver, amount);
        return amount;
    }
}

library NestVaultAccountingLogic {
    function convertToShares(
        uint256 assets,
        uint256 rate,
        NestShareOFT share,
        Math.Rounding rounding
    ) internal view returns (uint256) {
        if (rate == 0) return 0;
        return (assets * 1e18) / rate;
    }

    function convertToAssets(
        uint256 shares,
        uint256 rate,
        NestShareOFT share,
        Math.Rounding rounding
    ) internal view returns (uint256) {
        return (shares * rate) / 1e18;
    }

    function calculatePostFeeAmounts(
        uint256 assets,
        uint32 rate,
        uint256 flat
    ) internal pure returns (uint256 postFee, uint256 fee) {
        fee = (assets * rate) / 1e6 + flat;
        if (fee > assets) fee = assets;
        postFee = assets - fee;
    }

    function calculatePreFeeAmount(
        uint256 assets,
        uint32 rate,
        uint256 flat
    ) internal pure returns (uint256) {
        if (rate >= 1e6) return 0;
        return ((assets + flat) * 1e6) / (1e6 - rate);
    }
}

library NestVaultCoreValidationLogic {}

library NestVaultTransferLogic {
    function safeTransferFrom(IERC20 token, address from, address to, uint256 amount) internal {
        require(token.transferFrom(from, to, amount), "transfer failed");
    }
}

abstract contract Initializable {
    bool private _initialized;
    bool private _initializing;

    modifier onlyInitializing() {
        require(_initializing || !_initialized, "not initializing");
        _;
    }

    function _disableInitializers() internal {
        _initialized = true;
    }
}

abstract contract AuthUpgradeable {
    address public owner;
    Authority public authority;

    function __Auth_init(address _owner, Authority _authority) internal {
        owner = _owner;
        authority = _authority;
    }

    function isAuthorized(address user, bytes4 sig) internal view returns (bool) {
        return user == owner;
    }

    modifier requiresAuth() {
        require(isAuthorized(msg.sender, msg.sig), "unauthorized");
        _;
    }
}

abstract contract EIP712Upgradeable {
    string private _name;
    string private _version;
    bytes32 private _domainSeparator;

    function __EIP712_init(string memory name_, string memory version_) internal {
        _name = name_;
        _version = version_;
        _domainSeparator = keccak256(abi.encode(name_, version_));
    }

    function _domainSeparatorV4() internal view returns (bytes32) {
        return _domainSeparator;
    }
}

abstract contract ReentrancyGuardTransientUpgradeable {
    bool private _reentrancyGuardEntered;

    modifier nonReentrant() {
        require(!_reentrancyGuardEntered, "reentrant");
        _reentrancyGuardEntered = true;
        _;
        _reentrancyGuardEntered = false;
    }
}

abstract contract ERC20Upgradeable is IERC20, IERC20Metadata {
    function name() public view virtual override returns (string memory);
    function symbol() public view virtual override returns (string memory);
    function decimals() public view virtual override returns (uint8);
    function totalSupply() public view virtual override returns (uint256);
    function balanceOf(address) public view virtual override returns (uint256);
    function transfer(address, uint256) public virtual override returns (bool);
    function allowance(address, address) public view virtual override returns (uint256);
    function approve(address, uint256) public virtual override returns (bool);
    function transferFrom(address, address, uint256) public virtual override returns (bool);
}

abstract contract ERC4626Upgradeable is ERC20Upgradeable {
    IERC20 private _asset;

    function __ERC4626_init(IERC20 asset_) internal {
        _asset = asset_;
    }

    function asset() public view returns (address) {
        return address(_asset);
    }

    function totalAssets() public view virtual returns (uint256);
    function convertToShares(uint256 assets) public view virtual returns (uint256) {
        return _convertToShares(assets, Math.Rounding.Floor);
    }
    function convertToAssets(uint256 shares) public view virtual returns (uint256) {
        return _convertToAssets(shares, Math.Rounding.Floor);
    }
    function maxDeposit(address) public view virtual returns (uint256) { return type(uint256).max; }
    function previewDeposit(uint256 assets) public view virtual returns (uint256);
    function deposit(uint256 assets, address receiver) public virtual returns (uint256 shares) {
        shares = previewDeposit(assets);
        _deposit(msg.sender, receiver, assets, shares);
    }
    function maxMint(address) public view virtual returns (uint256) { return type(uint256).max; }
    function previewMint(uint256 shares) public view virtual returns (uint256);
    function mint(uint256 shares, address receiver) public virtual returns (uint256 assets) {
        assets = previewMint(shares);
        _deposit(msg.sender, receiver, assets, shares);
    }
    function maxWithdraw(address controller) public view virtual returns (uint256);
    function previewWithdraw(uint256 assets) public view virtual returns (uint256);
    function withdraw(uint256 assets, address receiver, address controller) public virtual returns (uint256 shares);
    function maxRedeem(address controller) public view virtual returns (uint256);
    function previewRedeem(uint256 shares) public view virtual returns (uint256);
    function redeem(uint256 shares, address receiver, address controller) public virtual returns (uint256 assets);

    function _convertToShares(uint256 assets, Math.Rounding rounding) internal view virtual returns (uint256);
    function _convertToAssets(uint256 shares, Math.Rounding rounding) internal view virtual returns (uint256);
    function _deposit(address caller, address receiver, uint256 assets, uint256 shares) internal virtual;
}

abstract contract NestVaultCore is
    Initializable,
    ERC4626Upgradeable,
    AuthUpgradeable,
    EIP712Upgradeable,
    IERC7540Operator,
    IERC7540Redeem,
    IERC165,
    ReentrancyGuardTransientUpgradeable
{
    using NestVaultOperatorLogic for NestVaultCoreTypes.NestVaultCoreStorage;
    using NestVaultRedeemLogic for NestVaultCoreTypes.NestVaultCoreStorage;
    using NestVaultDepositLogic for NestVaultCoreTypes.NestVaultCoreStorage;
    using NestVaultAdminLogic for NestVaultCoreTypes.NestVaultCoreStorage;
    using NestVaultCoreValidationLogic for NestVaultCoreTypes.NestVaultCoreStorage;
    using NestVaultAccountingLogic for uint256;
    using NestVaultTransferLogic for IERC20;

    uint256 internal constant REQUEST_ID = 0;

    NestShareOFT internal immutable SHARE;

    NestVaultCoreTypes.NestVaultCoreStorage private _nestVaultCoreStorage;

    constructor(address payable _share) {
        if (_share == address(0)) revert Errors.ZeroAddress();
        SHARE = NestShareOFT(_share);
        _disableInitializers();
    }

    function _getNestVaultCoreStorage() internal view returns (NestVaultCoreTypes.NestVaultCoreStorage storage) {
        return _nestVaultCoreStorage;
    }

    function __NestVaultCore_init(
        address _accountant,
        address _asset,
        address _owner,
        uint256 _minRate,
        address _operatorRegistry,
        string memory _version
    ) internal onlyInitializing {
        __NestVaultCore_init_unchained(_accountant, _asset, _owner, _minRate, _operatorRegistry);
        __EIP712_init(SHARE.name(), _version);
        __ERC4626_init(IERC20(_asset));
        __Auth_init(_owner, Authority(address(0)));
    }

    function __NestVaultCore_init_unchained(
        address _accountant,
        address _asset,
        address _owner,
        uint256 _minRate,
        address _operatorRegistry
    ) internal onlyInitializing {
        if (_accountant == address(0)) revert Errors.ZeroAddress();
        if (_asset == address(0)) revert Errors.ZeroAddress();
        if (_owner == address(0)) revert Errors.ZeroAddress();
        NestVaultCoreTypes.NestVaultCoreStorage storage $ = _getNestVaultCoreStorage();

        if (_minRate >= 10 ** IERC20Metadata(_asset).decimals()) {
            revert Errors.InvalidRate();
        }
        $.accountant = NestHubAccountant(_accountant);
        $.maxFees[NestVaultCoreTypes.Fees.InstantRedemption].rate = NestVaultCoreTypes.FEE_CAP;
        $.maxFees[NestVaultCoreTypes.Fees.Deposit].rate = NestVaultCoreTypes.FEE_CAP;
        $.maxFees[NestVaultCoreTypes.Fees.Redemption].rate = NestVaultCoreTypes.FEE_CAP;
        $.minRate = _minRate;
        $.executeSetOperatorRegistry(_operatorRegistry);
    }

    function share() external view virtual returns (address) {
        return address(SHARE);
    }

    function decimals() public view override(ERC20Upgradeable, IERC20Metadata) returns (uint8) {
        return SHARE.decimals();
    }

    function name() public view override(ERC20Upgradeable, IERC20Metadata) returns (string memory) {
        return SHARE.name();
    }

    function symbol() public view override(ERC20Upgradeable, IERC20Metadata) returns (string memory) {
        return SHARE.symbol();
    }

    function totalSupply() public view override(ERC20Upgradeable, IERC20) returns (uint256) {
        return SHARE.totalSupply();
    }

    function balanceOf(address _account) public view override(ERC20Upgradeable, IERC20) returns (uint256) {
        return SHARE.balanceOf(_account);
    }

    function allowance(address _owner, address _spender)
        public
        view
        override(ERC20Upgradeable, IERC20)
        returns (uint256)
    {
        return SHARE.allowance(_owner, _spender);
    }

    function transfer(address, uint256) public pure override(ERC20Upgradeable, IERC20) returns (bool) {
        revert("not supported");
    }

    function approve(address, uint256) public pure override(ERC20Upgradeable, IERC20) returns (bool) {
        revert("not supported");
    }

    function transferFrom(address, address, uint256) public pure override(ERC20Upgradeable, IERC20) returns (bool) {
        revert("not supported");
    }

    function setOperator(address _operator, bool _approved) public override returns (bool _success) {
        return _getNestVaultCoreStorage().executeSetOperator(_operator, _approved, msg.sender);
    }

    function isOperator(address _controller, address _operator) external view override returns (bool) {
        return _getNestVaultCoreStorage().isOperator(_controller, _operator);
    }

    function authorizeOperator(
        address _controller,
        address _operator,
        bool _approved,
        bytes32 _nonce,
        uint256 _deadline,
        bytes memory _signature
    ) public returns (bool _success) {
        return _getNestVaultCoreStorage()
            .executeAuthorizeOperator(
                _controller, _operator, _approved, _nonce, _deadline, _signature, EIP712Upgradeable._domainSeparatorV4()
            );
    }

    function supportsInterface(bytes4 _interfaceId) public pure virtual override returns (bool) {
        return _interfaceId == type(IERC7540Operator).interfaceId || _interfaceId == type(IERC165).interfaceId
            || _interfaceId == type(IERC7540Redeem).interfaceId || _interfaceId == type(IERC7575).interfaceId
            || _interfaceId == type(IERC20).interfaceId || _interfaceId == type(IERC20Metadata).interfaceId;
    }

    function requestRedeem(uint256 _shares, address _controller, address _owner)
        external
        override
        requiresAuth
        returns (uint256 _requestId)
    {
        IERC20(address(SHARE)).safeTransferFrom(_owner, address(this), _shares);
        _requestId = _getNestVaultCoreStorage()
            .executeRequestRedeem(_shares, _controller, _owner, msg.sender, IERC20(address(SHARE)));
    }

    function pendingRedeemRequest(uint256, address _controller) public view override returns (uint256 _pendingShares) {
        _pendingShares = _getNestVaultCoreStorage().pendingRedeem[_controller].shares;
    }

    function claimableRedeemRequest(uint256, address _controller)
        public
        view
        override
        returns (uint256 _claimableShares)
    {
        _claimableShares = _getNestVaultCoreStorage().claimableRedeem[_controller].shares;
    }

    function fulfillRedeem(address _controller, uint256 _shares)
        public
        requiresAuth
        nonReentrant
        returns (uint256 _assets)
    {
        _assets = _getNestVaultCoreStorage()
            .executeFulfillRedeem(_controller, _shares, SHARE, IERC20(asset()), _getValidatedRate());
    }

    function instantRedeem(uint256 _shares, address _receiver, address _owner)
        public
        requiresAuth
        nonReentrant
        returns (uint256 _postFeeAmount, uint256 _feeAmount)
    {
        IERC20(address(SHARE)).safeTransferFrom(_owner, address(this), _shares);
        (_postFeeAmount, _feeAmount) = _getNestVaultCoreStorage()
            .executeInstantRedeem(_shares, _receiver, _owner, msg.sender, SHARE, IERC20(asset()), _getValidatedRate());
    }

    function updateRedeem(uint256 _newShares, address _controller, address _receiver) external requiresAuth {
        _getNestVaultCoreStorage()
            .executeUpdateRedeem(_newShares, _controller, _receiver, msg.sender, IERC20(address(SHARE)));
    }

    function withdraw(uint256 _assets, address _receiver, address _controller)
        public
        override
        requiresAuth
        returns (uint256 _shares)
    {
        _shares = _getNestVaultCoreStorage()
            .executeWithdraw(_assets, _receiver, _controller, msg.sender, IERC20(asset()));
    }

    function redeem(uint256 _shares, address _receiver, address _controller)
        public
        override
        requiresAuth
        returns (uint256 _assets)
    {
        _assets = _getNestVaultCoreStorage().executeRedeem(_shares, _receiver, _controller, msg.sender, IERC20(asset()));
    }

    function _deposit(address _caller, address _receiver, uint256 _assets, uint256 _shares) internal virtual override {
        _getNestVaultCoreStorage()
            .executeDeposit(
                _caller, _receiver, _assets, _shares, SHARE, IERC20(asset()), isAuthorized(msg.sender, msg.sig)
            );
    }

    function _getValidatedRate() internal view returns (uint256 _rate) {
        NestVaultCoreTypes.NestVaultCoreStorage storage $ = _getNestVaultCoreStorage();

        _rate = $.accountant.getRateInQuoteSafe(IERC20(asset()));

        if (_rate == 0) revert Errors.InvalidRate();

        if (_rate < $.minRate || _rate > NestVaultCoreTypes.UPPER_BOUND_RATE_CAP) {
            revert Errors.RateOutOfBounds();
        }
    }

    function _convertToShares(uint256 _assets, Math.Rounding _rounding) internal view override returns (uint256) {
        return _assets.convertToShares(_getValidatedRate(), SHARE, _rounding);
    }

    function _convertToAssets(uint256 _shares, Math.Rounding _rounding) internal view override returns (uint256) {
        return _shares.convertToAssets(_getValidatedRate(), SHARE, _rounding);
    }

    function _convertToAssetsForInstantRedeem(uint256 _shares)
        internal
        view
        returns (uint256 _postFeeAmount, uint256 _feeAmount)
    {
        NestVaultCoreTypes.Fee storage fee = _getNestVaultCoreStorage().fees[NestVaultCoreTypes.Fees.InstantRedemption];
        uint256 _assets = _convertToAssets(_shares, Math.Rounding.Floor);
        (_postFeeAmount, _feeAmount) = _assets.calculatePostFeeAmounts(fee.rate, fee.flat);
    }

    function previewDeposit(uint256 _assets) public view virtual override returns (uint256) {
        NestVaultCoreTypes.Fee storage fee = _getNestVaultCoreStorage().fees[NestVaultCoreTypes.Fees.Deposit];
        (uint256 _postFeeAssets,) = _assets.calculatePostFeeAmounts(fee.rate, fee.flat);
        return _convertToShares(_postFeeAssets, Math.Rounding.Floor);
    }

    function previewMint(uint256 _shares) public view virtual override returns (uint256) {
        NestVaultCoreTypes.Fee storage fee = _getNestVaultCoreStorage().fees[NestVaultCoreTypes.Fees.Deposit];
        uint256 _postFeeAssets = _convertToAssets(_shares, Math.Rounding.Ceil);
        return _postFeeAssets.calculatePreFeeAmount(fee.rate, fee.flat);
    }

    function totalAssets() public view override returns (uint256) {
        return totalSupply().convertToAssets(_getValidatedRate(), SHARE, Math.Rounding.Floor);
    }

    function maxWithdraw(address _controller) public view virtual override returns (uint256) {
        return _getNestVaultCoreStorage().claimableRedeem[_controller].assets;
    }

    function maxRedeem(address _controller) public view virtual override returns (uint256) {
        return _getNestVaultCoreStorage().claimableRedeem[_controller].shares;
    }

    function previewWithdraw(uint256) public pure virtual override returns (uint256) {
        revert Errors.ERC7540AsyncFlow();
    }

    function previewRedeem(uint256) public pure virtual override returns (uint256) {
        revert Errors.ERC7540AsyncFlow();
    }

    function setAccountant(address _accountant) external requiresAuth {
        _getNestVaultCoreStorage().executeSetAccountant(_accountant, IERC20(asset()));
    }

    function setFee(NestVaultCoreTypes.Fees _f, NestVaultCoreTypes.Fee calldata _fee) external requiresAuth {
        _getNestVaultCoreStorage().executeSetFee(_f, _fee);
    }

    function setMaxFee(NestVaultCoreTypes.Fees _f, NestVaultCoreTypes.Fee calldata _maxFee) external requiresAuth {
        _getNestVaultCoreStorage().executeSetMaxFee(_f, _maxFee);
    }

    function setOperatorRegistry(address _operatorRegistry) external requiresAuth {
        _getNestVaultCoreStorage().executeSetOperatorRegistry(_operatorRegistry);
    }

    function claimFee(NestVaultCoreTypes.Fees _f, address _receiver)
        external
        nonReentrant
        returns (uint256 _feeAmount)
    {
        if (msg.sender != address(SHARE)) revert Errors.OnlyCallableByNestShare();
        _feeAmount = _getNestVaultCoreStorage().executeClaimFee(_f, _receiver, IERC20(asset()));
    }

    function previewFulfillRedeem(uint256 _shares) public view returns (uint256 _postFeeAmount, uint256 _feeAmount) {
        NestVaultCoreTypes.Fee storage fee = _getNestVaultCoreStorage().fees[NestVaultCoreTypes.Fees.Redemption];
        uint256 _assets = _convertToAssets(_shares, Math.Rounding.Floor);
        (_postFeeAmount, _feeAmount) = _assets.calculatePostFeeAmounts(fee.rate, fee.flat);
    }

    function previewInstantRedeem(uint256 _shares) public view returns (uint256 _postFeeAmount, uint256 _feeAmount) {
        (_postFeeAmount, _feeAmount) = _convertToAssetsForInstantRedeem(_shares);
    }

    function fees(NestVaultCoreTypes.Fees _f) external view returns (uint32 _rate, uint256 _flat) {
        NestVaultCoreTypes.Fee storage fee = _getNestVaultCoreStorage().fees[_f];
        return (fee.rate, fee.flat);
    }

    function maxFees(NestVaultCoreTypes.Fees _f) external view returns (uint32 _rate, uint256 _flat) {
        NestVaultCoreTypes.Fee storage maxFee = _getNestVaultCoreStorage().maxFees[_f];
        return (maxFee.rate, maxFee.flat);
    }

    function minRate() external view returns (uint256) {
        return _getNestVaultCoreStorage().minRate;
    }

    function totalPendingShares() external view returns (uint256) {
        return _getNestVaultCoreStorage().totalPendingShares;
    }

    function claimableFees(NestVaultCoreTypes.Fees _f) external view returns (uint256) {
        return _getNestVaultCoreStorage().claimableFees[_f];
    }

    function authorizations(address _controller, bytes32 _nonce) external view returns (bool) {
        return _getNestVaultCoreStorage().authorizations[_controller][_nonce];
    }

    function accountant() external view returns (NestHubAccountant) {
        return _getNestVaultCoreStorage().accountant;
    }

    function operatorRegistry() external view returns (OperatorRegistry) {
        return _getNestVaultCoreStorage().operatorRegistry;
    }
}