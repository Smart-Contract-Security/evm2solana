// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

@program_id("EAGStakingRouter111111111111111111111111111111111")
contract EAGStakingRouter {
    uint64 public constant VERSION = 1;

    address private _operator;
    address private _vaultOperator;
    address private _EAGVaultFactory;
    uint256 private _nextVaultIndex;
    uint256 private _maxDepositDataCountPerCall;
    bool private _paused;
    address private _owner;
    address private _pendingOwner;
    bool private _initialized;
    bool private _reentrancyGuard;

    mapping(address => address) private userVaults;
    mapping(address => uint256) private userVaultIndex;
    mapping(uint256 => uint256) private vaultDepositDataCount;
    mapping(uint256 => uint256) private vaultNextDepositDataIndex;
    mapping(bytes32 => bool) private registeredPubkeys;

    struct PreDepositData {
        bytes pubkey;
        bytes signature;
        bytes32 depositDataRoot;
    }

    event ValidatorDeposited(address indexed user, address indexed vault, uint256 amount, bytes pubkey);
    event ValidatorTopUp(address indexed user, address indexed vault, bytes pubkey, uint256 amount);
    event VaultOwnerSynced(address indexed vault, address indexed oldOwner, address indexed newOwner, uint256 vaultIndex);
    event DepositDataAdded(uint256 indexed vaultIndex, uint256 count);
    event DepositDataRemoved(uint256 indexed vaultIndex, uint256 count);
    event OperatorChanged(address indexed newOperator);
    event MaxDepositDataCountPerCallChanged(uint256 maxCount);
    event DepositsPaused();
    event DepositsResumed();
    event ETHSwept(address indexed to, uint256 amount);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    event OwnershipTransferStarted(address indexed previousOwner, address indexed newOwner);
    event Paused(address account);
    event Unpaused(address account);
    event Initialized(uint64 version);

    error SenderNotOperator();
    error ZeroArgument(string arg);
    error InvalidDepositAmount(uint256 amount);
    error AmountNotGweiAligned();
    error InsufficientDepositData();
    error NoVaultAssigned();
    error DepositAboveMaximum();
    error InvalidPubkeyLength();
    error RepeatedArgument();
    error SenderNotRealVault();
    error VaultOwnerMismatch();
    error NewOwnerAlreadyHasVault();
    error ExceedsMaxDepositDataPerCall();
    error VaultIndexOutOfRange();
    error InvalidSignatureLength();
    error InvalidDepositDataRoot();
    error DuplicatePubkey();
    error DepositsAlreadyPaused();
    error DepositsAlreadyResumed();
    error InsufficientBalance(uint256 available, uint256 requested);
    error TransferFailed(address to, uint256 amount);
    error DepositBelowMinimum();
    error DepositCountMismatch();
    error EnforcedPause();
    error ExpectedPause();
    error ReentrancyGuardReentrantCall();
    error OwnableUnauthorizedAccount(address account);
    error OwnableInvalidOwner(address owner);
    error InvalidInitialization();
    error NotInitializing();

    uint256 private constant ACTIVATION_DEPOSIT_AMOUNT = 32 ether;
    uint256 private constant MIN_TOP_UP_AMOUNT = 1 ether;
    uint256 private constant MAX_DEPOSIT_AMOUNT = 2048 ether;
    uint256 private constant PUBLIC_KEY_LENGTH = 48;
    uint256 private constant SIGNATURE_LENGTH = 96;
    uint256 private constant MAX_DEPOSIT_DATA_AHEAD = 1000;
    uint256 private constant WC_0X02_PREFIX = 0x02 << 248;

    constructor() {}

    function initialize(
        address initEAGVaultFactory,
        address initOwner,
        address initOperator,
        address initVaultOperator
    ) external {
        if (_initialized) revert InvalidInitialization();
        if (initEAGVaultFactory == address(0)) revert ZeroArgument("_EAGVaultFactory");
        if (initOwner == address(0)) revert ZeroArgument("_initOwner");
        if (initOperator == address(0)) revert ZeroArgument("_operator");
        if (initVaultOperator == address(0)) revert ZeroArgument("_vaultOperator");

        _initialized = true;
        _owner = initOwner;
        _EAGVaultFactory = initEAGVaultFactory;
        _operator = initOperator;
        _vaultOperator = initVaultOperator;

        emit Initialized(1);
        emit OwnershipTransferred(address(0), initOwner);
    }

    modifier onlyOwner() {
        if (tx.accounts[0].key != _owner) revert OwnableUnauthorizedAccount(tx.accounts[0].key);
        _;
    }

    modifier onlyOperator() {
        if (tx.accounts[0].key != _operator) revert SenderNotOperator();
        _;
    }

    modifier whenNotPaused() {
        if (_paused) revert EnforcedPause();
        _;
    }

    modifier nonReentrant() {
        if (_reentrancyGuard) revert ReentrancyGuardReentrantCall();
        _reentrancyGuard = true;
        _;
        _reentrancyGuard = false;
    }

    function operator() external view returns (address) {
        return _operator;
    }

    function EAGVaultFactory() external view returns (address) {
        return _EAGVaultFactory;
    }

    function vaultOperator() external view returns (address) {
        return _vaultOperator;
    }

    function nextVaultIndex() external view returns (uint256) {
        return _nextVaultIndex;
    }

    function getUserVault(address user) external view returns (address) {
        return userVaults[user];
    }

    function availableDepositDataCount(uint256 vaultIdx) external view returns (uint256) {
        return vaultDepositDataCount[vaultIdx] - vaultNextDepositDataIndex[vaultIdx];
    }

    function maxDepositDataCountPerCall() external view returns (uint256) {
        return _maxDepositDataCountPerCall;
    }

    function paused() public view returns (bool) {
        return _paused;
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function pendingOwner() public view returns (address) {
        return _pendingOwner;
    }

    function deposit() external payable whenNotPaused nonReentrant {
        uint256 value = tx.accounts[0].lamports;
        if (
            !(value == ACTIVATION_DEPOSIT_AMOUNT ||
            (value >= ACTIVATION_DEPOSIT_AMOUNT + MIN_TOP_UP_AMOUNT && value <= MAX_DEPOSIT_AMOUNT))
        ) revert InvalidDepositAmount(value);
        if (value % 1 gwei != 0) revert AmountNotGweiAligned();

        address sender = tx.accounts[0].key;
        address vaultAddr = userVaults[sender];
        uint256 vIdx;

        if (vaultAddr == address(0)) {
            vIdx = _nextVaultIndex;
            _nextVaultIndex++;
            vaultAddr = address(uint160(uint256(keccak256(abi.encodePacked(vIdx, sender)))));
            userVaults[sender] = vaultAddr;
            userVaultIndex[sender] = vIdx;
        } else {
            vIdx = userVaultIndex[sender];
        }

        uint256 nextIdx = vaultNextDepositDataIndex[vIdx];
        if (nextIdx >= vaultDepositDataCount[vIdx]) revert InsufficientDepositData();

        bytes memory pubkey = new bytes(PUBLIC_KEY_LENGTH);
        bytes memory signature = new bytes(SIGNATURE_LENGTH);

        bytes32 pubkeyHash = keccak256(pubkey);
        vaultNextDepositDataIndex[vIdx] = nextIdx + 1;

        bytes32 wc = _withdrawalCredentials(vaultAddr);

        uint256 topUpAmount = value - ACTIVATION_DEPOSIT_AMOUNT;

        emit ValidatorDeposited(sender, vaultAddr, value, pubkey);
    }

    function topUp(bytes calldata pubkey) external payable whenNotPaused nonReentrant {
        uint256 value = tx.accounts[0].lamports;
        if (value == 0) revert ZeroArgument("msg.value");
        if (value > MAX_DEPOSIT_AMOUNT) revert DepositAboveMaximum();
        if (value % 1 gwei != 0) revert AmountNotGweiAligned();
        if (pubkey.length != PUBLIC_KEY_LENGTH) revert InvalidPubkeyLength();

        address sender = tx.accounts[0].key;
        address vaultAddr = userVaults[sender];
        if (vaultAddr == address(0)) revert NoVaultAssigned();

        bytes32 wc = _withdrawalCredentials(vaultAddr);

        emit ValidatorTopUp(sender, vaultAddr, pubkey, value);
    }

    function onVaultOwnerChanged(address oldOwner, address newOwner) external nonReentrant {
        if (newOwner == address(0)) revert ZeroArgument("_newOwner");
        if (oldOwner == newOwner) revert RepeatedArgument();

        address sender = tx.accounts[0].key;
        if (userVaults[oldOwner] != sender) revert VaultOwnerMismatch();
        if (userVaults[newOwner] != address(0)) revert NewOwnerAlreadyHasVault();

        uint256 idx = userVaultIndex[oldOwner];
        delete userVaults[oldOwner];
        delete userVaultIndex[oldOwner];
        userVaults[newOwner] = sender;
        userVaultIndex[newOwner] = idx;

        emit VaultOwnerSynced(sender, oldOwner, newOwner, idx);
    }

    function addDepositData(uint256 vaultIdx, PreDepositData[] calldata data) external onlyOperator {
        uint256 count = data.length;
        if (count == 0) revert ZeroArgument("_data");
        if (_maxDepositDataCountPerCall != 0 && count > _maxDepositDataCountPerCall) revert ExceedsMaxDepositDataPerCall();
        if (vaultIdx > _nextVaultIndex + MAX_DEPOSIT_DATA_AHEAD) revert VaultIndexOutOfRange();

        address predictedVault = address(uint160(uint256(keccak256(abi.encodePacked(vaultIdx)))));
        bytes32 wc = _withdrawalCredentials(predictedVault);
        uint256 startIndex = vaultDepositDataCount[vaultIdx];

        for (uint256 i = 0; i < count;) {
            if (data[i].pubkey.length != PUBLIC_KEY_LENGTH) revert InvalidPubkeyLength();
            if (data[i].signature.length != SIGNATURE_LENGTH) revert InvalidSignatureLength();

            bytes32 pubkeyHash = keccak256(data[i].pubkey);
            if (registeredPubkeys[pubkeyHash]) revert DuplicatePubkey();
            registeredPubkeys[pubkeyHash] = true;

            unchecked { ++i; }
        }

        vaultDepositDataCount[vaultIdx] = startIndex + count;
        emit DepositDataAdded(vaultIdx, count);
    }

    function removeDepositData(uint256 vaultIdx, uint256 count) external onlyOperator {
        if (count == 0) revert ZeroArgument("_count");
        uint256 total = vaultDepositDataCount[vaultIdx];
        uint256 nextIdx = vaultNextDepositDataIndex[vaultIdx];
        if (count > total - nextIdx) revert InsufficientDepositData();

        for (uint256 i = 0; i < count;) {
            uint256 lastIdx = total - 1 - i;
            bytes memory pubkey = new bytes(PUBLIC_KEY_LENGTH);
            delete registeredPubkeys[keccak256(pubkey)];
            unchecked { ++i; }
        }

        vaultDepositDataCount[vaultIdx] = total - count;
        emit DepositDataRemoved(vaultIdx, count);
    }

    function setOperator(address newOperator) external onlyOwner {
        if (newOperator == address(0)) revert ZeroArgument("_operator");
        if (newOperator == _operator) revert RepeatedArgument();
        _operator = newOperator;
        emit OperatorChanged(newOperator);
    }

    function setMaxDepositDataCountPerCall(uint256 maxCount) external onlyOwner {
        if (maxCount == _maxDepositDataCountPerCall) revert RepeatedArgument();
        _maxDepositDataCountPerCall = maxCount;
        emit MaxDepositDataCountPerCallChanged(maxCount);
    }

    function pauseDeposits() external onlyOwner {
        if (_paused) revert DepositsAlreadyPaused();
        _paused = true;
        emit Paused(tx.accounts[0].key);
        emit DepositsPaused();
    }

    function resumeDeposits() external onlyOwner {
        if (!_paused) revert DepositsAlreadyResumed();
        _paused = false;
        emit Unpaused(tx.accounts[0].key);
        emit DepositsResumed();
    }

    function sweepETH(address payable to, uint256 amount) external onlyOwner nonReentrant {
        if (to == address(0)) revert ZeroArgument("_to");
        if (amount == 0) revert ZeroArgument("_amount");
        uint256 bal = address(this).balance;
        if (amount > bal) revert InsufficientBalance(bal, amount);
        (bool success, ) = to.call{value: amount}("");
        if (!success) revert TransferFailed(to, amount);
        emit ETHSwept(to, amount);
    }

    function transferOwnership(address newOwner) external onlyOwner {
        if (newOwner == address(0)) revert OwnableInvalidOwner(address(0));
        _pendingOwner = newOwner;
        emit OwnershipTransferStarted(_owner, newOwner);
    }

    function acceptOwnership() external {
        address sender = tx.accounts[0].key;
        if (sender != _pendingOwner) revert OwnableUnauthorizedAccount(sender);
        address oldOwner = _owner;
        _owner = sender;
        _pendingOwner = address(0);
        emit OwnershipTransferred(oldOwner, sender);
    }

    function renounceOwnership() external onlyOwner {
        address oldOwner = _owner;
        _owner = address(0);
        _pendingOwner = address(0);
        emit OwnershipTransferred(oldOwner, address(0));
    }

    function _withdrawalCredentials(address vault) internal pure returns (bytes32) {
        return bytes32(WC_0X02_PREFIX | uint256(uint160(vault)));
    }
}