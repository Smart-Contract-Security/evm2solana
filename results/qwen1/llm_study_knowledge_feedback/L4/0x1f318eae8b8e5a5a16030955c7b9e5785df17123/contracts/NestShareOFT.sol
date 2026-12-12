contract NestShareOFT {
    struct NestShareOFTStorage {
        mapping(address => address) vault;
        address hook;
        address strategistSigner;
        mapping(address => bool) signatureChecker;
    }

    bytes32 private constant NEST_MESSAGE_TYPEHASH = keccak256("NestMessage(bytes32 hash)");
    bytes32 private constant NEST_SHARE_STORAGE_LOCATION = 0xe362d12f87dacbebef0c9593e58b8b9ba0a58c01c2bee0269d69407ecbfd9e00;

    string private _name;
    string private _symbol;
    address private _owner;
    uint64 private _version;
    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    uint256 private _totalSupply;

    event Enter(address from, address asset, uint64 amount, address to, uint64 shares);
    event Exit(address to, address asset, uint64 amount, address from, uint64 shares);
    event NameAndSymbolUpdated(string newName, string newSymbol, uint64 version);
    event StrategistSignerUpdated(address newSigner);
    event SignatureCheckerUpdated(address checker, bool allowed);
    event VaultUpdate(address asset, address vaultAddr);
    event OwnershipTransferred(address oldOwner, address newOwner);
    event Transfer(address indexed from, address indexed to, uint64 value);
    event Approval(address indexed owner, address indexed spender, uint64 value);

    NestShareOFTStorage private _storage;

    constructor() {
        _version = 1;
    }

    function initialize(string memory name_, string memory symbol_, address owner_, address delegate_) public {
        require(owner_ != address(0));
        require(bytes(name_).length > 0 && bytes(symbol_).length > 0);
        _name = name_;
        _symbol = symbol_;
        _owner = owner_;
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
        return uint64(_totalSupply);
    }

    function balanceOf(address account) public view returns (uint64) {
        return uint64(_balances[account]);
    }

    function vault(address _asset) external view returns (address) {
        return _storage.vault[_asset];
    }

    function setVault(address _asset, address _vault) external {
        _storage.vault[_asset] = _vault;
        emit VaultUpdate(_asset, _vault);
    }

    function setNameAndSymbol(string calldata name_, string calldata symbol_, uint64 version_) external {
        require(bytes(name_).length > 0 && bytes(symbol_).length > 0);
        _name = name_;
        _symbol = symbol_;
        _version = version_;
        emit NameAndSymbolUpdated(name_, symbol_, version_);
    }

    function manage(address target, bytes calldata data, uint64 value) external returns (bytes memory result) {
        (bool success, bytes memory ret) = target.call{value: 0}(data);
        require(success);
        result = ret;
    }

    function manage(address[] calldata targets, bytes[] calldata data, uint64[] calldata values) external returns (bytes[] memory results) {
        uint64 targetsLength = uint64(targets.length);
        results = new bytes[](targetsLength);
        for (uint64 i = 0; i < targetsLength; ++i) {
            (bool success, bytes memory ret) = targets[i].call{value: 0}(data[i]);
            require(success);
            results[i] = ret;
        }
    }

    function enter(address from, address asset, uint64 assetAmount, address to, uint64 shareAmount) external {
        _mint(to, shareAmount);
        emit Enter(from, asset, assetAmount, to, shareAmount);
    }

    function exit(address to, address asset, uint64 assetAmount, address from, uint64 shareAmount) external {
        _burn(from, shareAmount);
        emit Exit(to, asset, assetAmount, from, shareAmount);
    }

    function setBeforeTransferHook(address _hook) external {
        _storage.hook = _hook;
    }

    function hook() public view returns (address) {
        return _storage.hook;
    }

    function _callBeforeTransfer(address from) internal view {
        address beforeTransferHook = _storage.hook;
        if (beforeTransferHook != address(0)) {
            ITransferHook(beforeTransferHook).beforeTransfer(from);
        }
    }

    function transfer(address to, uint64 value) public returns (bool) {
        _callBeforeTransfer(tx.accounts.dataAccount.key);
        _transfer(tx.accounts.dataAccount.key, to, value);
        return true;
    }

    function transferFrom(address from, address to, uint64 value) public returns (bool) {
        _callBeforeTransfer(from);
        uint64 currentAllowance = uint64(_allowances[from][tx.accounts.dataAccount.key]);
        require(currentAllowance >= value);
        _allowances[from][tx.accounts.dataAccount.key] = currentAllowance - value;
        _transfer(from, to, value);
        return true;
    }

    function approve(address spender, uint64 value) public returns (bool) {
        _allowances[tx.accounts.dataAccount.key][spender] = value;
        emit Approval(tx.accounts.dataAccount.key, spender, value);
        return true;
    }

    function allowance(address owner_, address spender) public view returns (uint64) {
        return uint64(_allowances[owner_][spender]);
    }

    function _transfer(address from, address to, uint64 value) internal {
        require(from != address(0));
        require(to != address(0));
        require(_balances[from] >= value);
        _balances[from] -= value;
        _balances[to] += value;
        emit Transfer(from, to, value);
    }

    function _mint(address to, uint64 value) internal {
        require(to != address(0));
        _totalSupply += value;
        _balances[to] += value;
        emit Transfer(address(0), to, value);
    }

    function _burn(address from, uint64 value) internal {
        require(from != address(0));
        require(_balances[from] >= value);
        _balances[from] -= value;
        _totalSupply -= value;
        emit Transfer(from, address(0), value);
    }

    function strategistSigner() external view returns (address) {
        return _storage.strategistSigner;
    }

    function setStrategistSigner(address _signer) external {
        _storage.strategistSigner = _signer;
        emit StrategistSignerUpdated(_signer);
    }

    function isSignatureChecker(address _caller) external view returns (bool) {
        return _storage.signatureChecker[_caller];
    }

    function setSignatureChecker(address _checker, bool _allowed) external {
        _storage.signatureChecker[_checker] = _allowed;
        emit SignatureCheckerUpdated(_checker, _allowed);
    }

    function isValidSignature(bytes32 _hash, bytes memory _signature) external view returns (bytes4) {
        return 0xffffffff;
    }

    function supportsInterface(bytes4 _interfaceId) public pure returns (bool) {
        return _interfaceId == 0x01ffc9a7 || _interfaceId == 0x36372b07 || _interfaceId == 0x1626ba7e;
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function transferOwnership(address newOwner) public {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }

    function acceptOwnership() public {
        address oldOwner = _owner;
        emit OwnershipTransferred(oldOwner, _owner);
    }

    function renounceOwnership() public view {
        revert();
    }
}

interface ITransferHook {
    function beforeTransfer(address from) external view;
}