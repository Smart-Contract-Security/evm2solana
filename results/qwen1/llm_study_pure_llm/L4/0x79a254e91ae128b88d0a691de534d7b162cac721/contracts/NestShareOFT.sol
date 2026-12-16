// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.0;

interface ITransferHook {
    function beforeTransfer(address from) external view;
}

interface IERC1271 {
    function isValidSignature(bytes32 hash, bytes memory signature) external view returns (bytes4 magicValue);
}

interface IERC165 {
    function supportsInterface(bytes4 interfaceId) external view returns (bool);
}

interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

interface IOFT {}

interface IERC7575Share is IERC165 {
    function vault(address asset) external view returns (address);
}

library Errors {
    error ZeroAddress();
    error EmptyNameOrSymbol();
    error RenounceOwnershipDisabled();
}

contract NestShareOFT is IERC7575Share, IERC1271 {
    struct NestShareOFTStorage {
        mapping(address => address) vaultMap;
        ITransferHook hook;
        address strategistSigner;
        mapping(address => bool) signatureChecker;
    }

    string private _name;
    string private _symbol;
    address private _owner;
    address private _pendingOwner;
    uint256 private _totalSupply;
    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    bool private _initialized;
    uint64 private _reinitializerVersion;

    NestShareOFTStorage private _storage;

    event Enter(address indexed from, address indexed asset, uint256 amount, address indexed to, uint256 shares);
    event Exit(address indexed to, address indexed asset, uint256 amount, address indexed from, uint256 shares);
    event NameAndSymbolUpdated(string newName, string newSymbol, uint64 version);
    event StrategistSignerUpdated(address indexed newSigner);
    event SignatureCheckerUpdated(address indexed checker, bool allowed);
    event VaultUpdate(address indexed asset, address indexed vault);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    modifier requiresAuth() {
        require(msg.sender == _owner, "unauthorized");
        _;
    }

    modifier initializer() {
        require(!_initialized, "already initialized");
        _initialized = true;
        _;
    }

    modifier reinitializer(uint64 version) {
        require(version > _reinitializerVersion, "invalid version");
        _reinitializerVersion = version;
        _;
    }

    constructor(address _lzEndpoint) {
        _initialized = true;
    }

    function initialize(string memory name_, string memory symbol_, address owner_, address delegate_)
        public
        initializer
    {
        if (owner_ == address(0)) revert Errors.ZeroAddress();
        if (bytes(name_).length == 0 || bytes(symbol_).length == 0) revert Errors.EmptyNameOrSymbol();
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

    function totalSupply() public view returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) public view returns (uint256) {
        return _balances[account];
    }

    function allowance(address owner_, address spender) public view returns (uint256) {
        return _allowances[owner_][spender];
    }

    function transfer(address to, uint256 amount) public returns (bool) {
        _update(msg.sender, to, amount);
        return true;
    }

    function approve(address spender, uint256 amount) public returns (bool) {
        _allowances[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) public returns (bool) {
        uint256 currentAllowance = _allowances[from][msg.sender];
        require(currentAllowance >= amount, "insufficient allowance");
        _allowances[from][msg.sender] = currentAllowance - amount;
        _update(from, to, amount);
        return true;
    }

    function vault(address _asset) external view returns (address) {
        return _storage.vaultMap[_asset];
    }

    function setVault(address _asset, address _vault) external requiresAuth {
        _storage.vaultMap[_asset] = _vault;
        emit VaultUpdate(_asset, _vault);
    }

    function setNameAndSymbol(string calldata name_, string calldata symbol_, uint64 version_)
        external
        requiresAuth
        reinitializer(version_)
    {
        if (bytes(name_).length == 0 || bytes(symbol_).length == 0) revert Errors.EmptyNameOrSymbol();
        _name = name_;
        _symbol = symbol_;
        emit NameAndSymbolUpdated(name_, symbol_, version_);
    }

    function manage(address target, bytes calldata data, uint256 value)
        external
        requiresAuth
        returns (bytes memory result)
    {
        (bool success, bytes memory ret) = target.call{value: value}(data);
        require(success, "call failed");
        result = ret;
    }

    function manage(address[] calldata targets, bytes[] calldata data, uint256[] calldata values)
        external
        requiresAuth
        returns (bytes[] memory results)
    {
        uint256 targetsLength = targets.length;
        results = new bytes[](targetsLength);
        for (uint256 i; i < targetsLength; ++i) {
            (bool success, bytes memory ret) = targets[i].call{value: values[i]}(data[i]);
            require(success, "call failed");
            results[i] = ret;
        }
    }

    function enter(address from, address asset, uint256 assetAmount, address to, uint256 shareAmount)
        external
        requiresAuth
    {
        if (assetAmount > 0) {
            IERC20(asset).transferFrom(from, address(this), assetAmount);
        }
        _mint(to, shareAmount);
        emit Enter(from, asset, assetAmount, to, shareAmount);
    }

    function exit(address to, address asset, uint256 assetAmount, address from, uint256 shareAmount)
        external
        requiresAuth
    {
        _burn(from, shareAmount);
        if (assetAmount > 0) {
            IERC20(asset).transfer(to, assetAmount);
        }
        emit Exit(to, asset, assetAmount, from, shareAmount);
    }

    function setBeforeTransferHook(address _hook) external requiresAuth {
        _storage.hook = ITransferHook(_hook);
    }

    function hook() public view returns (ITransferHook) {
        return _storage.hook;
    }

    function _callBeforeTransfer(address from) internal view {
        ITransferHook beforeTransferHook = _storage.hook;
        if (address(beforeTransferHook) != address(0)) beforeTransferHook.beforeTransfer(from);
    }

    function _update(address from, address to, uint256 value) internal {
        if (from != address(0)) {
            _callBeforeTransfer(from);
            uint256 fromBalance = _balances[from];
            require(fromBalance >= value, "insufficient balance");
            _balances[from] = fromBalance - value;
        } else {
            _totalSupply += value;
        }
        if (to != address(0)) {
            _balances[to] += value;
        } else {
            _totalSupply -= value;
        }
        emit Transfer(from, to, value);
    }

    function _mint(address to, uint256 amount) internal {
        _update(address(0), to, amount);
    }

    function _burn(address from, uint256 amount) internal {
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

    function isValidSignature(bytes32 _hash, bytes memory _signature) external view override returns (bytes4) {
        if (!_storage.signatureChecker[msg.sender]) return 0xffffffff;
        address signer = _storage.strategistSigner;
        if (signer == address(0)) return 0xffffffff;
        return 0xffffffff;
    }

    function supportsInterface(bytes4 _interfaceId) public pure override returns (bool) {
        return _interfaceId == type(IERC165).interfaceId
            || _interfaceId == type(IERC20).interfaceId
            || _interfaceId == type(IERC1271).interfaceId;
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function transferOwnership(address newOwner) public requiresAuth {
        _pendingOwner = newOwner;
    }

    function acceptOwnership() public {
        require(msg.sender == _pendingOwner, "not pending owner");
        address oldOwner = _owner;
        _owner = _pendingOwner;
        _pendingOwner = address(0);
        emit OwnershipTransferred(oldOwner, _owner);
    }

    function renounceOwnership() public view requiresAuth {
        revert Errors.RenounceOwnershipDisabled();
    }
}