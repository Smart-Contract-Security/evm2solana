// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.0;

interface ITransferHook {
    function beforeTransfer(address from) external view;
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

interface IERC7575Share is IERC165 {
    function vault(address asset) external view returns (address);
}

interface IOFT {
}

interface IERC1271 {
    function isValidSignature(bytes32 hash, bytes memory signature) external view returns (bytes4 magicValue);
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

    bytes32 private constant NEST_MESSAGE_TYPEHASH = keccak256("NestMessage(bytes32 hash)");
    bytes32 private constant NEST_SHARE_STORAGE_LOCATION = 0xe362d12f87dacbebef0c9593e58b8b9ba0a58c01c2bee0269d69407ecbfd9e00;

    string private _name;
    string private _symbol;
    address private _owner;
    bool private _initialized;
    uint64 private _reinitializerVersion;

    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    uint256 private _totalSupply;

    mapping(address => uint256) private _nonces;
    bytes32 private _DOMAIN_SEPARATOR;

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
        require(msg.sender == _owner, "Unauthorized");
        _;
    }

    modifier initializer() {
        require(!_initialized, "Already initialized");
        _;
        _initialized = true;
    }

    modifier reinitializer(uint64 version) {
        require(version > _reinitializerVersion, "Invalid reinitializer version");
        _;
        _reinitializerVersion = version;
    }

    constructor() {
        _initialized = true;
    }

    function initialize(string memory name_, string memory symbol_, address owner_, address) public initializer {
        if (owner_ == address(0)) revert Errors.ZeroAddress();
        if (bytes(name_).length == 0 || bytes(symbol_).length == 0) revert Errors.EmptyNameOrSymbol();
        _name = name_;
        _symbol = symbol_;
        _owner = owner_;
        _initialized = false;
        _updateDomainSeparator();
    }

    function _updateDomainSeparator() internal {
        _DOMAIN_SEPARATOR = keccak256(
            abi.encode(
                keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"),
                keccak256(bytes(_name)),
                keccak256(bytes("1")),
                block.chainid,
                address(this)
            )
        );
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

    function nonces(address account) public view returns (uint256) {
        return _nonces[account];
    }

    function DOMAIN_SEPARATOR() public view returns (bytes32) {
        return _DOMAIN_SEPARATOR;
    }

    function allowance(address owner_, address spender) public view returns (uint256) {
        return _allowances[owner_][spender];
    }

    function approve(address spender, uint256 amount) public returns (bool) {
        _allowances[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }

    function transfer(address to, uint256 amount) public returns (bool) {
        _update(msg.sender, to, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) public returns (bool) {
        uint256 currentAllowance = _allowances[from][msg.sender];
        if (currentAllowance != type(uint256).max) {
            require(currentAllowance >= amount, "Insufficient allowance");
            unchecked {
                _allowances[from][msg.sender] = currentAllowance - amount;
            }
        }
        _update(from, to, amount);
        return true;
    }

    function permit(address owner_, address spender, uint256 value, uint256 deadline, uint8 v, bytes32 r, bytes32 s) external {
        require(block.timestamp <= deadline, "Permit expired");
        uint256 nonce = _nonces[owner_]++;
        bytes32 structHash = keccak256(
            abi.encode(
                keccak256("Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)"),
                owner_,
                spender,
                value,
                nonce,
                deadline
            )
        );
        bytes32 hash = keccak256(abi.encodePacked("\x19\x01", _DOMAIN_SEPARATOR, structHash));
        address signer = ecrecover(hash, v, r, s);
        require(signer != address(0) && signer == owner_, "Invalid signature");
        _allowances[owner_][spender] = value;
        emit Approval(owner_, spender, value);
    }

    function _mint(address to, uint256 amount) internal {
        _update(address(0), to, amount);
    }

    function _burn(address from, uint256 amount) internal {
        _update(from, address(0), amount);
    }

    function _update(address from, address to, uint256 value) internal virtual {
        if (from != address(0)) {
            _callBeforeTransfer(from);
            require(_balances[from] >= value, "Insufficient balance");
            unchecked {
                _balances[from] -= value;
            }
        } else {
            _totalSupply += value;
        }
        if (to != address(0)) {
            unchecked {
                _balances[to] += value;
            }
        } else {
            _totalSupply -= value;
        }
        emit Transfer(from, to, value);
    }

    function vault(address _asset) external view returns (address) {
        return _getNestShareOFTStorage().vaultMap[_asset];
    }

    function setVault(address _asset, address _vault) external requiresAuth {
        _getNestShareOFTStorage().vaultMap[_asset] = _vault;
        emit VaultUpdate(_asset, _vault);
    }

    function setNameAndSymbol(string calldata newName, string calldata newSymbol, uint64 _version)
        external
        requiresAuth
        reinitializer(_version)
    {
        if (bytes(newName).length == 0 || bytes(newSymbol).length == 0) revert Errors.EmptyNameOrSymbol();
        _name = newName;
        _symbol = newSymbol;
        _updateDomainSeparator();
        emit NameAndSymbolUpdated(newName, newSymbol, _version);
    }

    function manage(address target, bytes calldata data, uint256 value)
        external
        requiresAuth
        returns (bytes memory result)
    {
        bool success;
        (success, result) = target.call{value: value}(data);
        require(success, "Call failed");
    }

    function manage(address[] calldata targets, bytes[] calldata data, uint256[] calldata values)
        external
        requiresAuth
        returns (bytes[] memory results)
    {
        uint256 targetsLength = targets.length;
        results = new bytes[](targetsLength);
        for (uint256 i; i < targetsLength; ++i) {
            bool success;
            (success, results[i]) = targets[i].call{value: values[i]}(data[i]);
            require(success, "Call failed");
        }
    }

    function enter(address from, address asset, uint256 assetAmount, address to, uint256 shareAmount)
        external
        requiresAuth
    {
        if (assetAmount > 0) {
            bool success = IERC20(asset).transferFrom(from, address(this), assetAmount);
            require(success, "Transfer failed");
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
            bool success = IERC20(asset).transfer(to, assetAmount);
            require(success, "Transfer failed");
        }
        emit Exit(to, asset, assetAmount, from, shareAmount);
    }

    function setBeforeTransferHook(address _hook) external requiresAuth {
        _getNestShareOFTStorage().hook = ITransferHook(_hook);
    }

    function hook() public view returns (ITransferHook) {
        return _getNestShareOFTStorage().hook;
    }

    function _callBeforeTransfer(address from) internal view {
        ITransferHook beforeTransferHook = _getNestShareOFTStorage().hook;
        if (address(beforeTransferHook) != address(0)) beforeTransferHook.beforeTransfer(from);
    }

    function strategistSigner() external view returns (address) {
        return _getNestShareOFTStorage().strategistSigner;
    }

    function setStrategistSigner(address _signer) external requiresAuth {
        _getNestShareOFTStorage().strategistSigner = _signer;
        emit StrategistSignerUpdated(_signer);
    }

    function isSignatureChecker(address _caller) external view returns (bool) {
        return _getNestShareOFTStorage().signatureChecker[_caller];
    }

    function setSignatureChecker(address _checker, bool _allowed) external requiresAuth {
        _getNestShareOFTStorage().signatureChecker[_checker] = _allowed;
        emit SignatureCheckerUpdated(_checker, _allowed);
    }

    function isValidSignature(bytes32 _hash, bytes memory _signature) external view override returns (bytes4) {
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();
        if (!$.signatureChecker[msg.sender]) return 0xffffffff;
        address signer = $.strategistSigner;
        if (signer == address(0)) return 0xffffffff;

        bytes32 wrapped = keccak256(
            abi.encodePacked(
                "\x19\x01",
                _DOMAIN_SEPARATOR,
                keccak256(abi.encode(NEST_MESSAGE_TYPEHASH, _hash))
            )
        );

        if (_signature.length != 65) return 0xffffffff;
        bytes32 r;
        bytes32 s;
        uint8 v;
        assembly {
            r := mload(add(_signature, 32))
            s := mload(add(_signature, 64))
            v := byte(0, mload(add(_signature, 96)))
        }
        address recovered = ecrecover(wrapped, v, r, s);
        if (recovered != address(0) && recovered == signer) {
            return IERC1271.isValidSignature.selector;
        }
        return 0xffffffff;
    }

    function supportsInterface(bytes4 _interfaceId) public pure override returns (bool) {
        return _interfaceId == type(IERC7575Share).interfaceId
            || _interfaceId == type(IERC165).interfaceId
            || _interfaceId == type(IERC20).interfaceId
            || _interfaceId == type(IERC1271).interfaceId;
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function transferOwnership(address newOwner) public requiresAuth {
        require(newOwner != address(0), "Zero address");
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }

    function acceptOwnership() public {
        address oldOwner = _owner;
        _owner = msg.sender;
        emit OwnershipTransferred(oldOwner, msg.sender);
    }

    function renounceOwnership() public view requiresAuth {
        revert Errors.RenounceOwnershipDisabled();
    }

    function _getNestShareOFTStorage() internal pure returns (NestShareOFTStorage storage $) {
        bytes32 slot = NEST_SHARE_STORAGE_LOCATION;
        assembly {
            $.slot := slot
        }
    }
}