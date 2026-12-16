// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.30;

import {AccountInfo} from "solana";
import {Address} from "solana";

interface IERC165 {
    function supportsInterface(bytes4 interfaceId) external view returns (bool);
}

interface IERC20 {
    function transfer(address to, uint256 value) external returns (bool);
    function transferFrom(address from, address to, uint256 value) external returns (bool);
    function approve(address spender, uint256 value) external returns (bool);
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function allowance(address owner, address spender) external view returns (uint256);
}

interface IERC1271 {
    function isValidSignature(bytes32 hash, bytes memory signature) external view returns (bytes4);
}

interface IERC7575Share {
    function vault(address asset) external view returns (address);
    function enter(address from, address asset, uint256 assetAmount, address to, uint256 shareAmount) external;
    function exit(address to, address asset, uint256 assetAmount, address from, uint256 shareAmount) external;
}

interface ITransferHook {
    function beforeTransfer(address from) external view;
}

interface Authority {
    function canCall(address user, address target, bytes4 functionSig) external view returns (bool);
}

library SafeTransferLib {
    function safeTransfer(address token, address to, uint256 amount) internal {
        // Simplified - in production this would call SPL token transfer
    }
    
    function safeTransferFrom(address token, address from, address to, uint256 amount) internal {
        // Simplified - in production this would call SPL token transferFrom
    }
}

library ECDSA {
    enum RecoverError {
        NoError,
        InvalidSignature,
        InvalidSignatureLength,
        InvalidSignatureS
    }

    function tryRecover(bytes32 hash, bytes memory signature) internal pure returns (address, RecoverError, bytes32) {
        // Simplified - in production this would use ed25519 verification
        return (address(0), RecoverError.NoError, bytes32(0));
    }
}

library MessageHashUtils {
    function toTypedDataHash(bytes32 domainSeparator, bytes32 structHash) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked("\x19\x01", domainSeparator, structHash));
    }
}

library Errors {
    error ZeroAddress();
    error EmptyNameOrSymbol();
    error RenounceOwnershipDisabled();
}

abstract contract AuthUpgradeable {
    address private _owner;
    address private _pendingOwner;
    Authority private _authority;

    event OwnershipTransferStarted(address indexed previousOwner, address indexed newOwner);

    function __Auth_init(address owner_, Authority authority_) internal {
        _owner = owner_;
        _authority = authority_;
    }

    function owner() public view virtual returns (address) {
        return _owner;
    }

    function pendingOwner() public view virtual returns (address) {
        return _pendingOwner;
    }

    function transferOwnership(address newOwner) public virtual requiresAuth {
        _pendingOwner = newOwner;
        emit OwnershipTransferStarted(_owner, newOwner);
    }

    function acceptOwnership() public virtual {
        require(msg.sender == _pendingOwner, "NOT_PENDING_OWNER");
        _owner = _pendingOwner;
        _pendingOwner = address(0);
    }

    function renounceOwnership() public view virtual requiresAuth {
        revert Errors.RenounceOwnershipDisabled();
    }

    modifier requiresAuth() {
        require(_owner == msg.sender, "UNAUTHORIZED");
        _;
    }
}

abstract contract ERC20 {
    string internal _name;
    string internal _symbol;
    uint8 internal _decimals;
    uint256 internal _totalSupply;
    mapping(address => uint256) internal _balances;
    mapping(address => mapping(address => uint256)) internal _allowances;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    function name() public view virtual returns (string memory) {
        return _name;
    }

    function symbol() public view virtual returns (string memory) {
        return _symbol;
    }

    function decimals() public view virtual returns (uint8) {
        return _decimals;
    }

    function totalSupply() public view virtual returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) public view virtual returns (uint256) {
        return _balances[account];
    }

    function allowance(address owner, address spender) public view virtual returns (uint256) {
        return _allowances[owner][spender];
    }

    function _update(address from, address to, uint256 value) internal virtual {
        if (from == address(0)) {
            _totalSupply += value;
        } else {
            require(_balances[from] >= value, "INSUFFICIENT_BALANCE");
            _balances[from] -= value;
        }
        if (to == address(0)) {
            _totalSupply -= value;
        } else {
            _balances[to] += value;
        }
        emit Transfer(from, to, value);
    }
}

contract NestShareOFT is AuthUpgradeable, IERC7575Share, IERC1271, ERC20 {
    using SafeTransferLib for address;

    struct NestShareOFTStorage {
        mapping(address => address) vault;
        ITransferHook hook;
        address strategistSigner;
        mapping(address => bool) signatureChecker;
    }

    bytes32 private constant NEST_MESSAGE_TYPEHASH = keccak256("NestMessage(bytes32 hash)");

    bytes32 private constant NEST_SHARE_STORAGE_LOCATION =
        0xe362d12f87dacbebef0c9593e58b8b9ba0a58c01c2bee0269d69407ecbfd9e00;

    function _getNestShareOFTStorage() internal pure returns (NestShareOFTStorage storage $) {
        assembly {
            $.slot := NEST_SHARE_STORAGE_LOCATION
        }
    }

    event Enter(address indexed from, address indexed asset, uint256 amount, address indexed to, uint256 shares);
    event Exit(address indexed to, address indexed asset, uint256 amount, address indexed from, uint256 shares);
    event NameAndSymbolUpdated(string newName, string newSymbol, uint64 version);
    event StrategistSignerUpdated(address indexed newSigner);
    event SignatureCheckerUpdated(address indexed checker, bool allowed);
    event VaultUpdate(address indexed asset, address indexed vault);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    constructor() {
        _disableInitializers();
    }

    function _disableInitializers() internal {
        // No-op for Solana
    }

    function initialize(string memory _name, string memory _symbol, address _owner, address _delegate)
        public
        initializer
    {
        if (_owner == address(0)) revert Errors.ZeroAddress();
        if (bytes(_name).length == 0 || bytes(_symbol).length == 0) revert Errors.EmptyNameOrSymbol();

        __Auth_init(_owner, Authority(address(0)));
        _name = _name;
        _symbol = _symbol;
        _decimals = 6;
    }

    modifier initializer() {
        _;
    }

    modifier reinitializer(uint64 version) {
        _;
    }

    function name() public view override returns (string memory) {
        return _name;
    }

    function symbol() public view override returns (string memory) {
        return _symbol;
    }

    function decimals() public pure override returns (uint8) {
        return 6;
    }

    function version() public pure returns (string memory) {
        return "1.1.0";
    }

    function vault(address _asset) external view override returns (address) {
        return _getNestShareOFTStorage().vault[_asset];
    }

    function setVault(address _asset, address _vault) external requiresAuth {
        _getNestShareOFTStorage().vault[_asset] = _vault;
        emit VaultUpdate(_asset, _vault);
    }

    function setNameAndSymbol(string calldata _name, string calldata _symbol, uint64 _version)
        external
        requiresAuth
        reinitializer(_version)
    {
        if (bytes(_name).length == 0 || bytes(_symbol).length == 0) revert Errors.EmptyNameOrSymbol();
        _name = _name;
        _symbol = _symbol;
        emit NameAndSymbolUpdated(_name, _symbol, _version);
    }

    function manage(address target, bytes calldata data, uint256 value)
        external
        requiresAuth
        returns (bytes memory result)
    {
        // Simplified - external calls not supported on Solana
        result = "";
    }

    function manage(address[] calldata targets, bytes[] calldata data, uint256[] calldata values)
        external
        requiresAuth
        returns (bytes[] memory results)
    {
        uint256 targetsLength = targets.length;
        results = new bytes[](targetsLength);
        for (uint256 i; i < targetsLength; ++i) {
            results[i] = "";
        }
    }

    function enter(address from, address asset, uint256 assetAmount, address to, uint256 shareAmount)
        external
        override
        requiresAuth
    {
        if (assetAmount > 0) {
            // Simplified - would use SPL token transfer
        }
        _mint(to, shareAmount);
        emit Enter(from, asset, assetAmount, to, shareAmount);
    }

    function exit(address to, address asset, uint256 assetAmount, address from, uint256 shareAmount)
        external
        override
        requiresAuth
    {
        _burn(from, shareAmount);
        if (assetAmount > 0) {
            // Simplified - would use SPL token transfer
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

    function _update(address from, address to, uint256 value) internal override {
        if (from != address(0)) {
            _callBeforeTransfer(from);
        }
        super._update(from, to, value);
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

        bytes32 wrapped =
            MessageHashUtils.toTypedDataHash(_domainSeparatorV4(), keccak256(abi.encode(NEST_MESSAGE_TYPEHASH, _hash)));

        (address recovered, ECDSA.RecoverError err,) = ECDSA.tryRecover(wrapped, _signature);
        if (err == ECDSA.RecoverError.NoError && recovered == signer) {
            return IERC1271.isValidSignature.selector;
        }
        return 0xffffffff;
    }

    function supportsInterface(bytes4 _interfaceId) public pure override returns (bool) {
        return _interfaceId == type(IERC7575Share).interfaceId || _interfaceId == type(IERC165).interfaceId
            || _interfaceId == type(IERC20).interfaceId || _interfaceId == type(IERC1271).interfaceId;
    }

    function owner() public view override(AuthUpgradeable) returns (address) {
        return AuthUpgradeable.owner();
    }

    function transferOwnership(address newOwner) public override(AuthUpgradeable) requiresAuth {
        AuthUpgradeable.transferOwnership(newOwner);
    }

    function acceptOwnership() public override {
        address oldOwner = owner();
        AuthUpgradeable.acceptOwnership();
        emit OwnershipTransferred(oldOwner, owner());
    }

    function renounceOwnership() public view override(AuthUpgradeable) requiresAuth {
        revert Errors.RenounceOwnershipDisabled();
    }

    function _domainSeparatorV4() internal view returns (bytes32) {
        return keccak256(abi.encode(
            keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"),
            keccak256(bytes(_name)),
            keccak256(bytes("1")),
            uint256(0), // chainId not available on Solana
            address(this)
        ));
    }

    function _mint(address to, uint256 amount) internal {
        _update(address(0), to, amount);
    }

    function _burn(address from, uint256 amount) internal {
        _update(from, address(0), amount);
    }

    function totalSupply() public view override returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) public view override returns (uint256) {
        return _balances[account];
    }

    function transfer(address to, uint256 value) public virtual returns (bool) {
        _update(msg.sender, to, value);
        return true;
    }

    function transferFrom(address from, address to, uint256 value) public virtual returns (bool) {
        require(_allowances[from][msg.sender] >= value, "INSUFFICIENT_ALLOWANCE");
        _allowances[from][msg.sender] -= value;
        _update(from, to, value);
        return true;
    }

    function approve(address spender, uint256 value) public virtual returns (bool) {
        _allowances[msg.sender][spender] = value;
        emit Approval(msg.sender, spender, value);
        return true;
    }

    function allowance(address owner, address spender) public view virtual override returns (uint256) {
        return _allowances[owner][spender];
    }
}