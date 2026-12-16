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

library NestVaultCoreTypes {
    uint32 internal constant FEE_CAP = 1_000_000;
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
        address accountant;
        mapping(Fees => Fee) fees;
        mapping(Fees => Fee) maxFees;
        uint256 minRate;
        address operatorRegistry;
        mapping(address => mapping(address => bool)) operators;
        mapping(address => RedeemRequest) pendingRedeem;
        mapping(address => RedeemRequest) claimableRedeem;
        uint256 totalPendingShares;
        mapping(Fees => uint256) claimableFees;
        mapping(address => mapping(bytes32 => bool)) authorizations;
    }

    function executeSetOperatorRegistry(NestVaultCoreStorage storage self, address registry) internal {
        self.operatorRegistry = registry;
    }

    function executeSetOperator(NestVaultCoreStorage storage self, address operator, bool approved, address sender) internal returns (bool) {
        self.operators[sender][operator] = approved;
        return true;
    }

    function isOperator(NestVaultCoreStorage storage self, address controller, address operator) internal view returns (bool) {
        return self.operators[controller][operator];
    }

    function executeAuthorizeOperator(
        NestVaultCoreStorage storage self,
        address controller,
        address operator,
        bool approved,
        bytes32 nonce,
        uint256 deadline,
        bytes memory signature,
        bytes32 domainSeparator
    ) internal returns (bool) {
        self.operators[controller][operator] = approved;
        self.authorizations[controller][nonce] = true;
        return true;
    }

    function executeRequestRedeem(
        NestVaultCoreStorage storage self,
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
        NestVaultCoreStorage storage self,
        address controller,
        uint256 shares,
        address shareToken,
        IERC20 assetToken,
        uint256 rate
    ) internal returns (uint256) {
        return 0;
    }

    function executeInstantRedeem(
        NestVaultCoreStorage storage self,
        uint256 shares,
        address receiver,
        address owner,
        address sender,
        address shareToken,
        IERC20 assetToken,
        uint256 rate
    ) internal returns (uint256, uint256) {
        return (0, 0);
    }

    function executeUpdateRedeem(
        NestVaultCoreStorage storage self,
        uint256 newShares,
        address controller,
        address receiver,
        address sender,
        IERC20 shareToken
    ) internal {
        self.pendingRedeem[controller].shares = newShares;
    }

    function executeWithdraw(
        NestVaultCoreStorage storage self,
        uint256 assets,
        address receiver,
        address controller,
        address sender,
        IERC20 assetToken
    ) internal returns (uint256) {
        return 0;
    }

    function executeRedeem(
        NestVaultCoreStorage storage self,
        uint256 shares,
        address receiver,
        address controller,
        address sender,
        IERC20 assetToken
    ) internal returns (uint256) {
        return 0;
    }

    function executeDeposit(
        NestVaultCoreStorage storage self,
        address caller,
        address receiver,
        uint256 assets,
        uint256 shares,
        address shareToken,
        IERC20 assetToken,
        bool authorized
    ) internal {}

    function executeSetAccountant(NestVaultCoreStorage storage self, address accountant, IERC20 assetToken) internal {
        self.accountant = accountant;
    }

    function executeSetFee(NestVaultCoreStorage storage self, Fees f, Fee memory fee) internal {
        self.fees[f] = fee;
    }

    function executeSetMaxFee(NestVaultCoreStorage storage self, Fees f, Fee memory maxFee) internal {
        self.maxFees[f] = maxFee;
    }

    function executeClaimFee(NestVaultCoreStorage storage self, Fees f, address receiver, IERC20 assetToken) internal returns (uint256) {
        uint256 amount = self.claimableFees[f];
        self.claimableFees[f] = 0;
        return amount;
    }
}

library NestVaultOperatorLogic {}
library NestVaultRedeemLogic {}
library NestVaultDepositLogic {}
library NestVaultAdminLogic {}
library NestVaultCoreValidationLogic {}
library NestVaultTransferLogic {
    function safeTransferFrom(IERC20 token, address from, address to, uint256 amount) internal {
        token.transferFrom(from, to, amount);
    }
}

library NestVaultAccountingLogic {
    function convertToShares(uint256 assets, uint256 rate, address share, Math.Rounding rounding) internal view returns (uint256) {
        if (rate == 0) return 0;
        return (assets * (10 ** uint256(IERC20Metadata(share).decimals()))) / rate;
    }

    function convertToAssets(uint256 shares, uint256 rate, address share, Math.Rounding rounding) internal view returns (uint256) {
        return (shares * rate) / (10 ** uint256(IERC20Metadata(share).decimals()));
    }

    function calculatePostFeeAmounts(uint256 assets, uint32 rate, uint256 flat) internal pure returns (uint256 postFee, uint256 fee) {
        fee = flat + (assets * rate) / 1_000_000;
        postFee = assets > fee ? assets - fee : 0;
    }

    function calculatePreFeeAmount(uint256 assets, uint32 rate, uint256 flat) internal pure returns (uint256) {
        if (rate >= 1_000_000) return 0;
        return ((assets + flat) * 1_000_000) / (1_000_000 - rate);
    }
}

abstract contract Initializable {
    bool private _initialized;
    modifier onlyInitializing() {
        require(!_initialized);
        _;
    }
    function _disableInitializers() internal {
        _initialized = true;
    }
}

abstract contract ERC20Upgradeable is IERC20, IERC20Metadata {
    string private _name;
    string private _symbol;
    function name() public view virtual override returns (string memory) { return _name; }
    function symbol() public view virtual override returns (string memory) { return _symbol; }
    function decimals() public view virtual override returns (uint8) { return 18; }
    function totalSupply() public view virtual override returns (uint256) { return 0; }
    function balanceOf(address) public view virtual override returns (uint256) { return 0; }
    function transfer(address, uint256) public virtual override returns (bool) { return true; }
    function allowance(address, address) public view virtual override returns (uint256) { return 0; }
    function approve(address, uint256) public virtual override returns (bool) { return true; }
    function transferFrom(address, address, uint256) public virtual override returns (bool) { return true; }
}

abstract contract ERC4626Upgradeable is ERC20Upgradeable {
    IERC20 private _asset;
    function __ERC4626_init(IERC20 asset_) internal {
        _asset = asset_;
    }
    function asset() public view returns (address) { return address(_asset); }
    function totalAssets() public view virtual returns (uint256) { return 0; }
    function convertToShares(uint256 assets) public view virtual returns (uint256) { return _convertToShares(assets, Math.Rounding.Floor); }
    function convertToAssets(uint256 shares) public view virtual returns (uint256) { return _convertToAssets(shares, Math.Rounding.Floor); }
    function maxDeposit(address) public view virtual returns (uint256) { return type(uint256).max; }
    function previewDeposit(uint256 assets) public view virtual returns (uint256) { return assets; }
    function deposit(uint256 assets, address receiver) public virtual returns (uint256) { return 0; }
    function maxMint(address) public view virtual returns (uint256) { return type(uint256).max; }
    function previewMint(uint256 shares) public view virtual returns (uint256) { return shares; }
    function mint(uint256 shares, address receiver) public virtual returns (uint256) { return 0; }
    function maxWithdraw(address controller) public view virtual returns (uint256) { return 0; }
    function previewWithdraw(uint256 assets) public view virtual returns (uint256) { return assets; }
    function withdraw(uint256 assets, address receiver, address controller) public virtual returns (uint256) { return 0; }
    function maxRedeem(address controller) public view virtual returns (uint256) { return 0; }
    function previewRedeem(uint256 shares) public view virtual returns (uint256) { return shares; }
    function redeem(uint256 shares, address receiver, address controller) public virtual returns (uint256) { return 0; }
    function _convertToShares(uint256 assets, Math.Rounding rounding) internal view virtual returns (uint256) { return assets; }
    function _convertToAssets(uint256 shares, Math.Rounding rounding) internal view virtual returns (uint256) { return shares; }
    function _deposit(address caller, address receiver, uint256 assets, uint256 shares) internal virtual {}
}

abstract contract AuthUpgradeable {
    address public owner;
    address public authority;
    function __Auth_init(address _owner, address _authority) internal {
        owner = _owner;
        authority = _authority;
    }
    function isAuthorized(address user, bytes4 sig) internal view returns (bool) {
        return user == owner;
    }
    modifier requiresAuth(address sender, bytes4 sig) {
        require(isAuthorized(sender, sig));
        _;
    }
}

abstract contract EIP712Upgradeable {
    bytes32 private _domainSeparator;
    function __EIP712_init(string memory name_, string memory version_) internal {
        _domainSeparator = keccak256(abi.encode(name_, version_));
    }
    function _domainSeparatorV4() internal view returns (bytes32) {
        return _domainSeparator;
    }
}

abstract contract ERC165 is IERC165 {
    function supportsInterface(bytes4 interfaceId) public view virtual override returns (bool) {
        return interfaceId == bytes4(uint32(0x01ffc9a7));
    }
}

abstract contract ReentrancyGuardTransientUpgradeable {
    bool private _reentrancyGuard;
    modifier nonReentrant() {
        require(!_reentrancyGuard);
        _reentrancyGuard = true;
        _;
        _reentrancyGuard = false;
    }
}

@program_id("NestVau1tCore1111111111111111111111111111111")
contract NestVaultCore is
    Initializable,
    ERC4626Upgradeable,
    AuthUpgradeable,
    EIP712Upgradeable,
    IERC7540Operator,
    IERC7540Redeem,
    ERC165,
    ReentrancyGuardTransientUpgradeable
{
    using NestVaultAccountingLogic for uint256;
    using NestVaultTransferLogic for IERC20;

    uint256 internal constant REQUEST_ID = 0;

    @account(true)
    address internal SHARE;

    NestVaultCoreTypes.NestVaultCoreStorage private _nestVaultCoreStorage;

    constructor(@payer payer address payable _share) {
        require(_share != address(0));
        SHARE = _share;
        _disableInitializers();
    }

    function _getNestVaultCoreStorage() internal view returns (NestVaultCoreTypes.NestVaultCoreStorage storage $) {
        return _nestVaultCoreStorage;
    }

    function __NestVaultCore_init(
        address _accountant,
        address assetAddr,
        address _owner,
        uint256 _minRate,
        address _operatorRegistry,
        string memory _version
    ) internal {
        __NestVaultCore_init_unchained(_accountant, assetAddr, _owner, _minRate, _operatorRegistry);
        __EIP712_init(IERC20Metadata(SHARE).name(), _version);
        __ERC4626_init(IERC20(assetAddr));
        __Auth_init(_owner, address(0));
    }

    function __NestVaultCore_init_unchained(
        address _accountant,
        address assetAddr,
        address _owner,
        uint256 _minRate,
        address _operatorRegistry
    ) internal {
        require(_accountant != address(0));
        require(assetAddr != address(0));
        require(_owner != address(0));
        NestVaultCoreTypes.NestVaultCoreStorage storage $ = _getNestVaultCoreStorage();

        require(_minRate < 10 ** uint256(IERC20Metadata(assetAddr).decimals()));
        $.accountant = _accountant;
        $.maxFees[NestVaultCoreTypes.Fees.InstantRedemption].rate = NestVaultCoreTypes.FEE_CAP;
        $.maxFees[NestVaultCoreTypes.Fees.Deposit].rate = NestVaultCoreTypes.FEE_CAP;
        $.maxFees[NestVaultCoreTypes.Fees.Redemption].rate = NestVaultCoreTypes.FEE_CAP;
        $.minRate = _minRate;
        NestVaultCoreTypes.executeSetOperatorRegistry($, _operatorRegistry);
    }

    function share() external view virtual returns (address) {
        return SHARE;
    }

    function decimals() public view override(ERC20Upgradeable, IERC20Metadata) returns (uint8) {
        return IERC20Metadata(SHARE).decimals();
    }

    function name() public view override(ERC20Upgradeable, IERC20Metadata) returns (string memory) {
        return IERC20Metadata(SHARE).name();
    }

    function symbol() public view override(ERC20Upgradeable, IERC20Metadata) returns (string memory) {
        return IERC20Metadata(SHARE).symbol();
    }

    function totalSupply() public view override(ERC20Upgradeable, IERC20) returns (uint256) {
        return IERC20(SHARE).totalSupply();
    }

    function balanceOf(address _account) public view override(ERC20Upgradeable, IERC20) returns (uint256) {
        return IERC20(SHARE).balanceOf(_account);
    }

    function allowance(address _owner, address _spender)
        public
        view
        override(ERC20Upgradeable, IERC20)
        returns (uint256)
    {
        return IERC20(SHARE).allowance(_owner, _spender);
    }

    function setOperator(address _operator, bool _approved) public override returns (bool _success) {
        return NestVaultCoreTypes.executeSetOperator(_getNestVaultCoreStorage(), _operator, _approved, tx.accounts[0].key);
    }

    function isOperator(address _controller, address _operator) external view override returns (bool) {
        return NestVaultCoreTypes.isOperator(_getNestVaultCoreStorage(), _controller, _operator);
    }

    function authorizeOperator(
        address _controller,
        address _operator,
        bool _approved,
        bytes32 _nonce,
        uint256 _deadline,
        bytes memory _signature
    ) public returns (bool _success) {
        return NestVaultCoreTypes.executeAuthorizeOperator(
            _getNestVaultCoreStorage(),
            _controller, _operator, _approved, _nonce, _deadline, _signature, EIP712Upgradeable._domainSeparatorV4()
        );
    }

    function supportsInterface(bytes4 _interfaceId) public pure override(ERC165, IERC165) returns (bool) {
        return _interfaceId == bytes4(uint32(0x01ffc9a7));
    }

    function requestRedeem(uint256 _shares, address _controller, address _owner)
        external
        override
        requiresAuth(tx.accounts[0].key, msg.sig)
        returns (uint256 _requestId)
    {
        IERC20(SHARE).safeTransferFrom(_owner, address(this), _shares);
        _requestId = NestVaultCoreTypes.executeRequestRedeem(_getNestVaultCoreStorage(), _shares, _controller, _owner, tx.accounts[0].key, IERC20(SHARE));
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
        requiresAuth(tx.accounts[0].key, msg.sig)
        nonReentrant
        returns (uint256 _assets)
    {
        _assets = NestVaultCoreTypes.executeFulfillRedeem(_getNestVaultCoreStorage(), _controller, _shares, SHARE, IERC20(asset()), _getValidatedRate());
    }

    function instantRedeem(uint256 _shares, address _receiver, address _owner)
        public
        requiresAuth(tx.accounts[0].key, msg.sig)
        nonReentrant
        returns (uint256 _postFeeAmount, uint256 _feeAmount)
    {
        IERC20(SHARE).safeTransferFrom(_owner, address(this), _shares);
        (_postFeeAmount, _feeAmount) = NestVaultCoreTypes.executeInstantRedeem(_getNestVaultCoreStorage(), _shares, _receiver, _owner, tx.accounts[0].key, SHARE, IERC20(asset()), _getValidatedRate());
    }

    function updateRedeem(uint256 _newShares, address _controller, address _receiver) external requiresAuth(tx.accounts[0].key, msg.sig) {
        NestVaultCoreTypes.executeUpdateRedeem(_getNestVaultCoreStorage(), _newShares, _controller, _receiver, tx.accounts[0].key, IERC20(SHARE));
    }

    function withdraw(uint256 _assets, address _receiver, address _controller)
        public
        override(ERC4626Upgradeable, IERC20)
        requiresAuth(tx.accounts[0].key, msg.sig)
        returns (uint256 _shares)
    {
        _shares = NestVaultCoreTypes.executeWithdraw(_getNestVaultCoreStorage(), _assets, _receiver, _controller, tx.accounts[0].key, IERC20(asset()));
    }

    function redeem(uint256 _shares, address _receiver, address _controller)
        public
        override(ERC4626Upgradeable, IERC20)
        requiresAuth(tx.accounts[0].key, msg.sig)
        returns (uint256 _assets)
    {
        _assets = NestVaultCoreTypes.executeRedeem(_getNestVaultCoreStorage(), _shares, _receiver, _controller, tx.accounts[0].key, IERC20(asset()));
    }

    function _deposit(address _caller, address _receiver, uint256 _assets, uint256 _shares) internal virtual override {
        NestVaultCoreTypes.executeDeposit(
            _getNestVaultCoreStorage(),
            _caller, _receiver, _assets, _shares, SHARE, IERC20(asset()), isAuthorized(tx.accounts[0].key, msg.sig)
        );
    }

    function _getValidatedRate() internal view returns (uint256 _rate) {
        NestVaultCoreTypes.NestVaultCoreStorage storage $ = _getNestVaultCoreStorage();

        _rate = NestHubAccountant($.accountant).getRateInQuoteSafe(IERC20(asset()));

        require(_rate != 0);
        require(_rate >= $.minRate && _rate <= NestVaultCoreTypes.UPPER_BOUND_RATE_CAP);
    }

    function _convertToShares(uint256 _assets, Math.Rounding _rounding) internal view override returns (uint256) {
        return NestVaultAccountingLogic.convertToShares(_assets, _getValidatedRate(), SHARE, _rounding);
    }

    function _convertToAssets(uint256 _shares, Math.Rounding _rounding) internal view override returns (uint256) {
        return NestVaultAccountingLogic.convertToAssets(_shares, _getValidatedRate(), SHARE, _rounding);
    }

    function _convertToAssetsForInstantRedeem(uint256 _shares)
        internal
        view
        returns (uint256 _postFeeAmount, uint256 _feeAmount)
    {
        NestVaultCoreTypes.Fee storage fee = _getNestVaultCoreStorage().fees[NestVaultCoreTypes.Fees.InstantRedemption];
        uint256 _assets = _convertToAssets(_shares, Math.Rounding.Floor);
        (_postFeeAmount, _feeAmount) = NestVaultAccountingLogic.calculatePostFeeAmounts(_assets, fee.rate, fee.flat);
    }

    function previewDeposit(uint256 _assets) public view virtual override returns (uint256) {
        NestVaultCoreTypes.Fee storage fee = _getNestVaultCoreStorage().fees[NestVaultCoreTypes.Fees.Deposit];
        (uint256 _postFeeAssets,) = NestVaultAccountingLogic.calculatePostFeeAmounts(_assets, fee.rate, fee.flat);
        return _convertToShares(_postFeeAssets, Math.Rounding.Floor);
    }

    function previewMint(uint256 _shares) public view virtual override returns (uint256) {
        NestVaultCoreTypes.Fee storage fee = _getNestVaultCoreStorage().fees[NestVaultCoreTypes.Fees.Deposit];
        uint256 _postFeeAssets = _convertToAssets(_shares, Math.Rounding.Ceil);
        return NestVaultAccountingLogic.calculatePreFeeAmount(_postFeeAssets, fee.rate, fee.flat);
    }

    function totalAssets() public view override returns (uint256) {
        return NestVaultAccountingLogic.convertToAssets(totalSupply(), _getValidatedRate(), SHARE, Math.Rounding.Floor);
    }

    function maxWithdraw(address _controller) public view virtual override returns (uint256) {
        return _getNestVaultCoreStorage().claimableRedeem[_controller].assets;
    }

    function maxRedeem(address _controller) public view virtual override returns (uint256) {
        return _getNestVaultCoreStorage().claimableRedeem[_controller].shares;
    }

    function previewWithdraw(uint256) public pure virtual override returns (uint256) {
        revert("ERC7540AsyncFlow");
    }

    function previewRedeem(uint256) public pure virtual override returns (uint256) {
        revert("ERC7540AsyncFlow");
    }

    function setAccountant(address _accountant) external requiresAuth(tx.accounts[0].key, msg.sig) {
        NestVaultCoreTypes.executeSetAccountant(_getNestVaultCoreStorage(), _accountant, IERC20(asset()));
    }

    function setFee(NestVaultCoreTypes.Fees _f, NestVaultCoreTypes.Fee calldata _fee) external requiresAuth(tx.accounts[0].key, msg.sig) {
        NestVaultCoreTypes.executeSetFee(_getNestVaultCoreStorage(), _f, _fee);
    }

    function setMaxFee(NestVaultCoreTypes.Fees _f, NestVaultCoreTypes.Fee calldata _maxFee) external requiresAuth(tx.accounts[0].key, msg.sig) {
        NestVaultCoreTypes.executeSetMaxFee(_getNestVaultCoreStorage(), _f, _maxFee);
    }

    function setOperatorRegistry(address _operatorRegistry) external requiresAuth(tx.accounts[0].key, msg.sig) {
        NestVaultCoreTypes.executeSetOperatorRegistry(_getNestVaultCoreStorage(), _operatorRegistry);
    }

    function claimFee(NestVaultCoreTypes.Fees _f, address _receiver)
        external
        nonReentrant
        returns (uint256 _feeAmount)
    {
        require(tx.accounts[0].key == SHARE);
        _feeAmount = NestVaultCoreTypes.executeClaimFee(_getNestVaultCoreStorage(), _f, _receiver, IERC20(asset()));
    }

    function previewFulfillRedeem(uint256 _shares) public view returns (uint256 _postFeeAmount, uint256 _feeAmount) {
        NestVaultCoreTypes.Fee storage fee = _getNestVaultCoreStorage().fees[NestVaultCoreTypes.Fees.Redemption];
        uint256 _assets = _convertToAssets(_shares, Math.Rounding.Floor);
        (_postFeeAmount, _feeAmount) = NestVaultAccountingLogic.calculatePostFeeAmounts(_assets, fee.rate, fee.flat);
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

    function accountant() external view returns (address) {
        return _getNestVaultCoreStorage().accountant;
    }

    function operatorRegistry() external view returns (address) {
        return _getNestVaultCoreStorage().operatorRegistry;
    }
}

@program_id("NestHubAcct1111111111111111111111111111111")
contract NestHubAccountant {
    function getRateInQuoteSafe(IERC20 asset) public view returns (uint256) { return 0; }
}

@program_id("NestShareOFT1111111111111111111111111111111")
contract NestShareOFT is IERC20Metadata {
    function name() public view override returns (string memory) { return ""; }
    function symbol() public view override returns (string memory) { return ""; }
    function decimals() public view override returns (uint8) { return 18; }
    function totalSupply() public view override returns (uint256) { return 0; }
    function balanceOf(address) public view override returns (uint256) { return 0; }
    function transfer(address, uint256) public override returns (bool) { return true; }
    function allowance(address, address) public view override returns (uint256) { return 0; }
    function approve(address, uint256) public override returns (bool) { return true; }
    function transferFrom(address, address, uint256) public override returns (bool) { return true; }
}