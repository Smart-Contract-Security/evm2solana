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

interface IERC7575Share is IERC165, IERC20 {
    function vault(address asset) external view returns (address);
}

@program_id("NestShareOFT11111111111111111111111111111111")
contract NestShareOFT is IERC7575Share, IERC1271 {
    struct NestShareOFTStorage {
        mapping(address => address) vaultMap;
        address hookAddress;
        address strategistSigner;
        mapping(address => bool) signatureChecker;
    }

    bytes32 private constant NEST_MESSAGE_TYPEHASH = keccak256("NestMessage(bytes32 hash)");

    string private _name;
    string private _symbol;
    address private _owner;
    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    uint256 private _totalSupply;
    bool private _initialized;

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

    modifier requiresAuth(address caller) {
        require(caller == _owner);
        _;
    }

    modifier initializer() {
        require(!_initialized);
        _initialized = true;
        _;
    }

    constructor(address _lzEndpoint) {
        _initialized = true;
    }

    function initialize(string memory name_, string memory symbol_, address owner_, address delegate_) public initializer {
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

    function totalSupply() public view override returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) public view override returns (uint256) {
        return _balances[account];
    }

    function allowance(address owner_, address spender) public view override returns (uint256) {
        return _allowances[owner_][spender];
    }

    function transfer(address caller, address to, uint256 amount) public override returns (bool) {
        _update(caller, to, amount);
        return true;
    }

    function approve(address caller, address spender, uint256 amount) public override returns (bool) {
        _allowances[caller][spender] = amount;
        emit Approval(caller, spender, amount);
        return true;
    }

    function transferFrom(address caller, address from, address to, uint256 amount) public override returns (bool) {
        uint256 currentAllowance = _allowances[from][caller];
        require(currentAllowance >= amount);
        if (currentAllowance != type(uint256).max) {
            _allowances[from][caller] = currentAllowance - amount;
        }
        _update(from, to, amount);
        return true;
    }

    function vault(address _asset) external view override returns (address) {
        return _getNestShareOFTStorage().vaultMap[_asset];
    }

    function setVault(address caller, address _asset, address _vault) external requiresAuth(caller) {
        _getNestShareOFTStorage().vaultMap[_asset] = _vault;
        emit VaultUpdate(_asset, _vault);
    }

    function setNameAndSymbol(address caller, string calldata newName, string calldata newSymbol, uint64 _version) external requiresAuth(caller) {
        require(bytes(newName).length > 0 && bytes(newSymbol).length > 0);
        _name = newName;
        _symbol = newSymbol;
        emit NameAndSymbolUpdated(newName, newSymbol, _version);
    }

    function manage(address caller, address target, bytes calldata data, uint256 value) external requiresAuth(caller) returns (bytes memory result) {
        (bool success, bytes memory ret) = target.call(data);
        require(success);
        result = ret;
    }

    function manage(address caller, address[] calldata targets, bytes[] calldata data, uint256[] calldata values) external requiresAuth(caller) returns (bytes[] memory results) {
        uint256 targetsLength = targets.length;
        results = new bytes[](targetsLength);
        for (uint256 i; i < targetsLength; ++i) {
            (bool success, bytes memory ret) = targets[i].call(data[i]);
            require(success);
            results[i] = ret;
        }
    }

    function enter(address caller, address from, address asset, uint256 assetAmount, address to, uint256 shareAmount) external requiresAuth(caller) {
        if (assetAmount > 0) {
            require(IERC20(asset).transferFrom(from, address(this), assetAmount));
        }
        _mint(to, shareAmount);
        emit Enter(from, asset, assetAmount, to, shareAmount);
    }

    function exit(address caller, address to, address asset, uint256 assetAmount, address from, uint256 shareAmount) external requiresAuth(caller) {
        _burn(from, shareAmount);
        if (assetAmount > 0) {
            require(IERC20(asset).transfer(to, assetAmount));
        }
        emit Exit(to, asset, assetAmount, from, shareAmount);
    }

    function setBeforeTransferHook(address caller, address _hook) external requiresAuth(caller) {
        _getNestShareOFTStorage().hookAddress = _hook;
    }

    function hook() public view returns (address) {
        return _getNestShareOFTStorage().hookAddress;
    }

    function strategistSigner() external view returns (address) {
        return _getNestShareOFTStorage().strategistSigner;
    }

    function setStrategistSigner(address caller, address _signer) external requiresAuth(caller) {
        _getNestShareOFTStorage().strategistSigner = _signer;
        emit StrategistSignerUpdated(_signer);
    }

    function isSignatureChecker(address _caller) external view returns (bool) {
        return _getNestShareOFTStorage().signatureChecker[_caller];
    }

    function setSignatureChecker(address caller, address _checker, bool _allowed) external requiresAuth(caller) {
        _getNestShareOFTStorage().signatureChecker[_checker] = _allowed;
        emit SignatureCheckerUpdated(_checker, _allowed);
    }

    function isValidSignature(address caller, bytes32 _hash, bytes memory _signature) external view override returns (bytes4) {
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();
        if (!$.signatureChecker[caller]) return 0xffffffff;
        address signer = $.strategistSigner;
        if (signer == address(0)) return 0xffffffff;
        return 0xffffffff;
    }

    function supportsInterface(bytes4 _interfaceId) public pure override returns (bool) {
        return _interfaceId == 0x01ffc9a7 || _interfaceId == 0x36372b07 || _interfaceId == 0x1626ba7e;
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function transferOwnership(address caller, address newOwner) public requiresAuth(caller) {
        require(newOwner != address(0));
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }

    function acceptOwnership() public {
        address oldOwner = _owner;
        emit OwnershipTransferred(oldOwner, _owner);
    }

    function renounceOwnership(address caller) public view requiresAuth(caller) {
        revert("RenounceOwnershipDisabled");
    }

    function _getNestShareOFTStorage() internal view returns (NestShareOFTStorage storage $) {
        return _storage;
    }

    function _callBeforeTransfer(address from) internal view {
        address hookAddr = _getNestShareOFTStorage().hookAddress;
        if (hookAddr != address(0)) {
            ITransferHook(hookAddr).beforeTransfer(from);
        }
    }

    function _update(address from, address to, uint256 value) internal {
        if (from != address(0)) {
            _callBeforeTransfer(from);
            require(_balances[from] >= value);
            _balances[from] -= value;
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
}