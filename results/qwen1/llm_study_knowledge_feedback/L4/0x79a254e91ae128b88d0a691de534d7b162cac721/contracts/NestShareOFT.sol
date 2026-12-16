contract NestShareOFT {
    struct NestShareOFTStorage {
        mapping(address => address) vault;
        address hook;
        address strategistSigner;
        mapping(address => bool) signatureChecker;
    }

    bytes32 private constant NEST_MESSAGE_TYPEHASH = keccak256("NestMessage(bytes32 hash)");
    bytes32 private constant NEST_SHARE_STORAGE_LOCATION = 0xe362d12f87dacbebef0c9593e58b8b9ba0a58c01c2bee0269d69407ecbfd9e00;

    NestShareOFTStorage private _storage;

    event Enter(address from, address asset, uint64 amount, address to, uint64 shares);
    event Exit(address to, address asset, uint64 amount, address from, uint64 shares);
    event NameAndSymbolUpdated(string newName, string newSymbol, uint64 version);
    event StrategistSignerUpdated(address newSigner);
    event SignatureCheckerUpdated(address checker, bool allowed);
    event VaultUpdate(address asset, address vault);
    event OwnershipTransferred(address oldOwner, address newOwner);

    string private _name;
    string private _symbol;
    address private _owner;
    bool private _initialized;
    uint64 private _initVersion;

    mapping(address => uint64) private _balances;
    uint64 private _totalSupply;
    mapping(address => mapping(address => uint64)) private _allowances;

    constructor() {
        _initialized = true;
    }

    function initialize(string memory name_, string memory symbol_, address owner_, address delegate_) public {
        require(!_initialized, "already initialized");
        require(owner_ != address(0), "zero address");
        require(bytes(name_).length > 0 && bytes(symbol_).length > 0, "empty name or symbol");
        _name = name_;
        _symbol = symbol_;
        _owner = owner_;
        _initialized = true;
    }

    modifier requiresAuth() {
        _;
    }

    modifier initializer() {
        require(!_initialized, "already initialized");
        _;
    }

    modifier reinitializer(uint64 version) {
        require(version > _initVersion, "version too low");
        _;
        _initVersion = version;
    }

    function decimals() public pure returns (uint8) {
        return 6;
    }

    function version() public pure returns (string memory) {
        return "1.1.0";
    }

    function name() public view returns (string memory) {
        return _name;
    }

    function symbol() public view returns (string memory) {
        return _symbol;
    }

    function totalSupply() public view returns (uint64) {
        return _totalSupply;
    }

    function balanceOf(address account) public view returns (uint64) {
        return _balances[account];
    }

    function vault(address _asset) external view returns (address) {
        return _storage.vault[_asset];
    }

    function setVault(address _asset, address _vault) external requiresAuth {
        _storage.vault[_asset] = _vault;
        emit VaultUpdate(_asset, _vault);
    }

    function setNameAndSymbol(string calldata name_, string calldata symbol_, uint64 version_) external requiresAuth reinitializer(version_) {
        require(bytes(name_).length > 0 && bytes(symbol_).length > 0, "empty name or symbol");
        _name = name_;
        _symbol = symbol_;
        emit NameAndSymbolUpdated(name_, symbol_, version_);
    }

    function manage(address target, bytes calldata data, uint64 value) external requiresAuth returns (bytes memory result) {
        (bool success, bytes memory ret) = target.call(data);
        require(success, "call failed");
        result = ret;
    }

    function manage(address[] calldata targets, bytes[] calldata data, uint64[] calldata values) external requiresAuth returns (bytes[] memory results) {
        uint64 targetsLength = uint64(targets.length);
        results = new bytes[](targetsLength);
        for (uint64 i = 0; i < targetsLength; ++i) {
            (bool success, bytes memory ret) = targets[i].call(data[i]);
            require(success, "call failed");
            results[i] = ret;
        }
    }

    function enter(address from, address asset, uint64 assetAmount, address to, uint64 shareAmount) external requiresAuth {
        if (assetAmount > 0) {
            // SPL token transfer would happen here
        }
        _mint(to, shareAmount);
        emit Enter(from, asset, assetAmount, to, shareAmount);
    }

    function exit(address to, address asset, uint64 assetAmount, address from, uint64 shareAmount) external requiresAuth {
        _burn(from, shareAmount);
        if (assetAmount > 0) {
            // SPL token transfer would happen here
        }
        emit Exit(to, asset, assetAmount, from, shareAmount);
    }

    function setBeforeTransferHook(address _hook) external requiresAuth {
        _storage.hook = _hook;
    }

    function hook() public view returns (address) {
        return _storage.hook;
    }

    function _callBeforeTransfer(address from) internal view {
        address beforeTransferHook = _storage.hook;
        if (beforeTransferHook != address(0)) {
            // Hook call would happen here
        }
    }

    function _update(address from, address to, uint64 value) internal {
        if (from != address(0)) {
            _callBeforeTransfer(from);
        }
        if (from == address(0)) {
            _totalSupply += value;
        } else {
            require(_balances[from] >= value, "insufficient balance");
            _balances[from] -= value;
        }
        if (to == address(0)) {
            _totalSupply -= value;
        } else {
            _balances[to] += value;
        }
    }

    function _mint(address to, uint64 amount) internal {
        _update(address(0), to, amount);
    }

    function _burn(address from, uint64 amount) internal {
        _update(from, address(0), amount);
    }

    function strategistSigner() external view returns (address) {
        return _storage.strategistSigner;
    }

    function setStrategistSigner(address _signer) external requiresAuth {
        _storage.strategistSigner = _signer;
        emit StrategistSignerUpdated(_signer);
    }

    function isSignatureChecker(address _caller) external view returns (bool) {
        return _storage.signatureChecker[_caller];
    }

    function setSignatureChecker(address _checker, bool _allowed) external requiresAuth {
        _storage.signatureChecker[_checker] = _allowed;
        emit SignatureCheckerUpdated(_checker, _allowed);
    }

    function isValidSignature(bytes32 _hash, bytes memory _signature) external view returns (bytes4) {
        return 0xffffffff;
    }

    function supportsInterface(bytes4 _interfaceId) public pure returns (bool) {
        return _interfaceId == 0x01ffc9a7 || _interfaceId == 0x36372b07;
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function transferOwnership(address newOwner) public requiresAuth {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }

    function acceptOwnership() public {
        address oldOwner = _owner;
        emit OwnershipTransferred(oldOwner, _owner);
    }

    function renounceOwnership() public view requiresAuth {
        require(false, "renounce disabled");
    }

    function _EIP712Name() internal view returns (string memory) {
        return name();
    }

    function _EIP712Version() internal view returns (string memory) {
        return "1";
    }
}