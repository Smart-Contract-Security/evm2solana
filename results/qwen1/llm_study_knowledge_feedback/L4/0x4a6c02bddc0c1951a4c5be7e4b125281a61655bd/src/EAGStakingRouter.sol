contract EAGStakingRouter {
    uint64 public constant VERSION = 1;

    address private _operator;
    address private _vaultOperator;
    address private _EAGVaultFactory;
    uint64 private _nextVaultIndex;
    uint64 private _maxDepositDataCountPerCall;
    bool private _paused;
    address private _owner;
    address private _pendingOwner;

    mapping(address => address) private userVaults;
    mapping(address => uint64) private userVaultIndex;
    mapping(uint64 => uint64) private vaultDepositDataCount;
    mapping(uint64 => uint64) private vaultNextDepositDataIndex;
    mapping(bytes32 => bool) private registeredPubkeys;

    struct PreDepositData {
        bytes pubkey;
        bytes signature;
        bytes32 depositDataRoot;
    }

    event ValidatorDeposited(address indexed user, address indexed vault, uint64 amount, bytes pubkey);
    event ValidatorTopUp(address indexed user, address indexed vault, bytes pubkey, uint64 amount);
    event VaultOwnerSynced(address indexed vault, address indexed oldOwner, address indexed newOwner, uint64 idx);
    event DepositDataAdded(uint64 indexed vaultIndex, uint64 count);
    event DepositDataRemoved(uint64 indexed vaultIndex, uint64 count);
    event OperatorChanged(address indexed newOperator);
    event MaxDepositDataCountPerCallChanged(uint64 maxCount);
    event DepositsPaused();
    event DepositsResumed();
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    @payer(payer)
    @space(8192)
    constructor(@mutableSigner payer address) {
        _owner = payer.key;
    }

    function initialize(
        address initEAGVaultFactory,
        address initOwner,
        address initOperator,
        address initVaultOperator
    ) external {
        require(initEAGVaultFactory != address(0));
        require(initOwner != address(0));
        require(initOperator != address(0));
        require(initVaultOperator != address(0));
        require(_owner == address(0));

        _owner = initOwner;
        _EAGVaultFactory = initEAGVaultFactory;
        _operator = initOperator;
        _vaultOperator = initVaultOperator;
    }

    modifier onlyOwner() {
        require(tx.accounts.signer.key == _owner);
        _;
    }

    modifier onlyOperator() {
        require(tx.accounts.signer.key == _operator);
        _;
    }

    modifier whenNotPaused() {
        require(!_paused);
        _;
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

    function nextVaultIndex() external view returns (uint64) {
        return _nextVaultIndex;
    }

    function getUserVault(address _user) external view returns (address) {
        return userVaults[_user];
    }

    function availableDepositDataCount(uint64 _vaultIndex) external view returns (uint64) {
        return vaultDepositDataCount[_vaultIndex] - vaultNextDepositDataIndex[_vaultIndex];
    }

    function maxDepositDataCountPerCall() external view returns (uint64) {
        return _maxDepositDataCountPerCall;
    }

    function paused() public view returns (bool) {
        return _paused;
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function addDepositData(uint64 _vaultIndex, PreDepositData[] calldata _data) external onlyOperator {
        uint64 count = uint64(_data.length);
        require(count != 0);
        require(
            _maxDepositDataCountPerCall == 0 || count <= _maxDepositDataCountPerCall
        );
        require(_vaultIndex <= _nextVaultIndex + 1000);

        uint64 startIndex = vaultDepositDataCount[_vaultIndex];

        for (uint64 i = 0; i < count; i++) {
            require(_data[i].pubkey.length == 48);
            require(_data[i].signature.length == 96);

            bytes32 pubkeyHash = sha256(_data[i].pubkey);
            require(!registeredPubkeys[pubkeyHash]);
            registeredPubkeys[pubkeyHash] = true;
        }

        vaultDepositDataCount[_vaultIndex] = startIndex + count;
        emit DepositDataAdded(_vaultIndex, count);
    }

    function removeDepositData(uint64 _vaultIndex, uint64 _count) external onlyOperator {
        require(_count != 0);
        uint64 total = vaultDepositDataCount[_vaultIndex];
        uint64 nextIdx = vaultNextDepositDataIndex[_vaultIndex];
        require(_count <= total - nextIdx);

        vaultDepositDataCount[_vaultIndex] = total - _count;
        emit DepositDataRemoved(_vaultIndex, _count);
    }

    function setOperator(address newOperator) external onlyOwner {
        require(newOperator != address(0));
        require(newOperator != _operator);
        _operator = newOperator;
        emit OperatorChanged(newOperator);
    }

    function setMaxDepositDataCountPerCall(uint64 _maxCount) external onlyOwner {
        require(_maxCount != _maxDepositDataCountPerCall);
        _maxDepositDataCountPerCall = _maxCount;
        emit MaxDepositDataCountPerCallChanged(_maxCount);
    }

    function pauseDeposits() external onlyOwner {
        require(!_paused);
        _paused = true;
        emit DepositsPaused();
    }

    function resumeDeposits() external onlyOwner {
        require(_paused);
        _paused = false;
        emit DepositsResumed();
    }

    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0));
        _pendingOwner = newOwner;
    }

    function acceptOwnership() external {
        require(tx.accounts.signer.key == _pendingOwner);
        address oldOwner = _owner;
        _owner = _pendingOwner;
        _pendingOwner = address(0);
        emit OwnershipTransferred(oldOwner, _owner);
    }

    function onVaultOwnerChanged(address _oldOwner, address _newOwner) external {
        require(_newOwner != address(0));
        require(_oldOwner != _newOwner);

        address sender = tx.accounts.signer.key;
        require(userVaults[_oldOwner] == sender);
        require(userVaults[_newOwner] == address(0));

        uint64 idx = userVaultIndex[_oldOwner];
        delete userVaults[_oldOwner];
        delete userVaultIndex[_oldOwner];
        userVaults[_newOwner] = sender;
        userVaultIndex[_newOwner] = idx;

        emit VaultOwnerSynced(sender, _oldOwner, _newOwner, idx);
    }

    function getBalance() external view returns (uint64) {
        return tx.accounts.dataAccount.lamports;
    }
}