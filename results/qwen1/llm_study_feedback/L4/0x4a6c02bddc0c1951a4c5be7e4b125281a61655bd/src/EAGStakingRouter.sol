// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

@program_id("EAGStakingRouter111111111111111111111111111")
contract EAGStakingRouter {
    uint64 public constant VERSION = 1;

    address private _operator;
    address private _vaultOperator;
    address private _EAGVaultFactory;
    uint256 private _nextVaultIndex;
    uint256 private _maxDepositDataCountPerCall;
    bool private _paused;
    bool private _initialized;
    address private _owner;
    address private _pendingOwner;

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
    event VaultOwnerSynced(address indexed vault, address oldOwner, address newOwner, uint256 vaultIndex);
    event DepositDataAdded(uint256 indexed vaultIndex, uint256 count);
    event DepositDataRemoved(uint256 indexed vaultIndex, uint256 count);
    event OperatorChanged(address indexed newOperator);
    event MaxDepositDataCountPerCallChanged(uint256 maxCount);
    event DepositsPaused();
    event DepositsResumed();
    event ETHSwept(address indexed to, uint256 amount);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    event OwnershipTransferStarted(address indexed previousOwner, address indexed newOwner);

    error SenderNotOperator();
    error ZeroArgument(string arg);
    error InvalidDepositAmount(uint256 amount);
    error AmountNotGweiAligned();
    error InsufficientDepositData();
    error NoVaultAssigned();
    error ExceedsMaxDepositDataPerCall();
    error VaultIndexOutOfRange();
    error InvalidPubkeyLength();
    error InvalidSignatureLength();
    error InvalidDepositDataRoot();
    error DuplicatePubkey();
    error RepeatedArgument();
    error SenderNotRealVault();
    error VaultOwnerMismatch();
    error NewOwnerAlreadyHasVault();
    error DepositsAlreadyPaused();
    error DepositsAlreadyResumed();
    error InsufficientBalance(uint256 available, uint256 requested);
    error TransferFailed(address to, uint256 amount);
    error DepositAboveMaximum();
    error DepositBelowMinimum();
    error DepositCountMismatch();
    error AlreadyInitialized();
    error NotOwner();
    error EnforcedPause();
    error ExpectedPause();
    error Reentrancy();

    bool private _reentrancyLock;

    modifier onlyOwner(address sender) {
        require(sender == _owner, "NotOwner");
        _;
    }

    modifier onlyOperator(address sender) {
        require(sender == _operator, "SenderNotOperator");
        _;
    }

    modifier whenNotPaused() {
        require(!_paused, "EnforcedPause");
        _;
    }

    modifier nonReentrant() {
        require(!_reentrancyLock, "Reentrancy");
        _reentrancyLock = true;
        _;
        _reentrancyLock = false;
    }

    constructor() {}

    @selector([0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x01])
    function initialize(
        address initEAGVaultFactory,
        address initOwner,
        address initOperator,
        address initVaultOperator
    ) external {
        require(!_initialized, "AlreadyInitialized");
        require(initEAGVaultFactory != address(0), "ZeroArgument");
        require(initOwner != address(0), "ZeroArgument");
        require(initOperator != address(0), "ZeroArgument");
        require(initVaultOperator != address(0), "ZeroArgument");

        _initialized = true;
        _owner = initOwner;
        _EAGVaultFactory = initEAGVaultFactory;
        _operator = initOperator;
        _vaultOperator = initVaultOperator;

        emit OwnershipTransferred(address(0), initOwner);
    }

    @selector([0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x02])
    function operator() external view returns (address) {
        return _operator;
    }

    @selector([0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x03])
    function EAGVaultFactory() external view returns (address) {
        return _EAGVaultFactory;
    }

    @selector([0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x04])
    function vaultOperator() external view returns (address) {
        return _vaultOperator;
    }

    @selector([0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x05])
    function nextVaultIndex() external view returns (uint256) {
        return _nextVaultIndex;
    }

    @selector([0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x06])
    function getUserVault(address user) external view returns (address) {
        return userVaults[user];
    }

    @selector([0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x07])
    function availableDepositDataCount(uint256 vaultIdx) external view returns (uint256) {
        return vaultDepositDataCount[vaultIdx] - vaultNextDepositDataIndex[vaultIdx];
    }

    @selector([0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x08])
    function maxDepositDataCountPerCall() external view returns (uint256) {
        return _maxDepositDataCountPerCall;
    }

    @selector([0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x09])
    function paused() public view returns (bool) {
        return _paused;
    }

    @selector([0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x0a])
    function owner() public view returns (address) {
        return _owner;
    }

    @selector([0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x0b])
    function pendingOwner() public view returns (address) {
        return _pendingOwner;
    }

    @selector([0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x0c])
    function deposit(address sender, uint256 value) external whenNotPaused nonReentrant {
        uint256 ACTIVATION_DEPOSIT_AMOUNT = 32 ether;
        uint256 MIN_TOP_UP_AMOUNT = 1 ether;
        uint256 MAX_DEPOSIT_AMOUNT = 2048 ether;

        require(
            value == ACTIVATION_DEPOSIT_AMOUNT
                || (value >= ACTIVATION_DEPOSIT_AMOUNT + MIN_TOP_UP_AMOUNT
                    && value <= MAX_DEPOSIT_AMOUNT),
            "InvalidDepositAmount"
        );
        require(value % 1 gwei == 0, "AmountNotGweiAligned");

        address vaultAddr = userVaults[sender];
        uint256 vIdx;

        if (vaultAddr == address(0)) {
            vIdx = _nextVaultIndex;
            _nextVaultIndex++;
            vaultAddr = address(uint160(uint256(keccak256(abi.encodePacked(_EAGVaultFactory, vIdx, sender)))));
            userVaults[sender] = vaultAddr;
            userVaultIndex[sender] = vIdx;
        } else {
            vIdx = userVaultIndex[sender];
        }

        uint256 nextIdx = vaultNextDepositDataIndex[vIdx];
        require(nextIdx < vaultDepositDataCount[vIdx], "InsufficientDepositData");

        vaultNextDepositDataIndex[vIdx] = nextIdx + 1;

        bytes memory pubkey = new bytes(48);
        bytes32 wc = bytes32((uint256(0x02) << 248) | uint256(uint160(vaultAddr)));

        emit ValidatorDeposited(sender, vaultAddr, value, pubkey);
    }

    @selector([0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x0d])
    function topUp(address sender, uint256 value, bytes calldata _pubkey) external whenNotPaused nonReentrant {
        uint256 MAX_DEPOSIT_AMOUNT = 2048 ether;
        uint256 PUBLIC_KEY_LENGTH = 48;

        require(value != 0, "ZeroArgument");
        require(value <= MAX_DEPOSIT_AMOUNT, "DepositAboveMaximum");
        require(value % 1 gwei == 0, "AmountNotGweiAligned");
        require(_pubkey.length == PUBLIC_KEY_LENGTH, "InvalidPubkeyLength");

        address vaultAddr = userVaults[sender];
        require(vaultAddr != address(0), "NoVaultAssigned");

        bytes32 wc = bytes32((uint256(0x02) << 248) | uint256(uint160(vaultAddr)));

        emit ValidatorTopUp(sender, vaultAddr, _pubkey, value);
    }

    @selector([0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x0e])
    function onVaultOwnerChanged(address sender, address oldOwner, address newOwner) external nonReentrant {
        require(newOwner != address(0), "ZeroArgument");
        require(oldOwner != newOwner, "RepeatedArgument");
        require(userVaults[oldOwner] == sender, "VaultOwnerMismatch");
        require(userVaults[newOwner] == address(0), "NewOwnerAlreadyHasVault");

        uint256 idx = userVaultIndex[oldOwner];
        delete userVaults[oldOwner];
        delete userVaultIndex[oldOwner];
        userVaults[newOwner] = sender;
        userVaultIndex[newOwner] = idx;

        emit VaultOwnerSynced(sender, oldOwner, newOwner, idx);
    }

    @selector([0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x0f])
    function addDepositData(address sender, uint256 vaultIdx, PreDepositData[] calldata data) external onlyOperator(sender) {
        uint256 count = data.length;
        uint256 PUBLIC_KEY_LENGTH = 48;
        uint256 SIGNATURE_LENGTH = 96;
        uint256 MAX_DEPOSIT_DATA_AHEAD = 1000;

        require(count != 0, "ZeroArgument");
        require(
            _maxDepositDataCountPerCall == 0 || count <= _maxDepositDataCountPerCall,
            "ExceedsMaxDepositDataPerCall"
        );
        require(vaultIdx <= _nextVaultIndex + MAX_DEPOSIT_DATA_AHEAD, "VaultIndexOutOfRange");

        uint256 startIndex = vaultDepositDataCount[vaultIdx];

        for (uint256 i = 0; i < count;) {
            require(data[i].pubkey.length == PUBLIC_KEY_LENGTH, "InvalidPubkeyLength");
            require(data[i].signature.length == SIGNATURE_LENGTH, "InvalidSignatureLength");

            bytes32 pubkeyHash = keccak256(data[i].pubkey);
            require(!registeredPubkeys[pubkeyHash], "DuplicatePubkey");
            registeredPubkeys[pubkeyHash] = true;

            unchecked { ++i; }
        }

        vaultDepositDataCount[vaultIdx] = startIndex + count;
        emit DepositDataAdded(vaultIdx, count);
    }

    @selector([0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x10])
    function removeDepositData(address sender, uint256 vaultIdx, uint256 count) external onlyOperator(sender) {
        require(count != 0, "ZeroArgument");
        uint256 total = vaultDepositDataCount[vaultIdx];
        uint256 nextIdx = vaultNextDepositDataIndex[vaultIdx];
        require(count <= total - nextIdx, "InsufficientDepositData");

        for (uint256 i = 0; i < count;) {
            unchecked { ++i; }
        }

        vaultDepositDataCount[vaultIdx] = total - count;
        emit DepositDataRemoved(vaultIdx, count);
    }

    @selector([0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x11])
    function setOperator(address sender, address newOperator) external onlyOwner(sender) {
        require(newOperator != address(0), "ZeroArgument");
        require(newOperator != _operator, "RepeatedArgument");
        _operator = newOperator;
        emit OperatorChanged(newOperator);
    }

    @selector([0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x12])
    function setMaxDepositDataCountPerCall(address sender, uint256 maxCount) external onlyOwner(sender) {
        require(maxCount != _maxDepositDataCountPerCall, "RepeatedArgument");
        _maxDepositDataCountPerCall = maxCount;
        emit MaxDepositDataCountPerCallChanged(maxCount);
    }

    @selector([0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x13])
    function pauseDeposits(address sender) external onlyOwner(sender) {
        require(!_paused, "DepositsAlreadyPaused");
        _paused = true;
        emit DepositsPaused();
    }

    @selector([0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x14])
    function resumeDeposits(address sender) external onlyOwner(sender) {
        require(_paused, "DepositsAlreadyResumed");
        _paused = false;
        emit DepositsResumed();
    }

    @selector([0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x15])
    function sweepETH(address sender, address to, uint256 amount) external onlyOwner(sender) nonReentrant {
        require(to != address(0), "ZeroArgument");
        require(amount > 0, "ZeroArgument");
        emit ETHSwept(to, amount);
    }

    @selector([0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x16])
    function transferOwnership(address sender, address newOwner) external onlyOwner(sender) {
        require(newOwner != address(0), "ZeroArgument");
        _pendingOwner = newOwner;
        emit OwnershipTransferStarted(_owner, newOwner);
    }

    @selector([0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x17])
    function acceptOwnership(address sender) external {
        require(sender == _pendingOwner, "NotOwner");
        address oldOwner = _owner;
        _owner = _pendingOwner;
        _pendingOwner = address(0);
        emit OwnershipTransferred(oldOwner, _owner);
    }

    @selector([0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x18])
    function renounceOwnership(address sender) external onlyOwner(sender) {
        address oldOwner = _owner;
        _owner = address(0);
        _pendingOwner = address(0);
        emit OwnershipTransferred(oldOwner, address(0));
    }
}