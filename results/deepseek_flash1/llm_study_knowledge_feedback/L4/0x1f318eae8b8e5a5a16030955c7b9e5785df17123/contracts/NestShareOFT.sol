// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.30;

import {SafeTransferLib} from "@solmate/utils/SafeTransferLib.sol";

contract NestShareOFT {
    using SafeTransferLib for address;

    struct NestShareOFTStorage {
        mapping(address => address) vault;
        address hook;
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
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event OwnershipTransferred(address indexed oldOwner, address indexed newOwner);

    address private _owner;
    address private _pendingOwner;
    uint256 private _initializedVersion;

    string private _nameStorage;
    string private _symbolStorage;
    address private _delegateStorage;

    mapping(address => uint256) private _balances;
    uint256 private _totalSupply;
    mapping(address => mapping(address => uint256)) private _allowances;

    constructor() {
        _initializedVersion = type(uint256).max;
    }

    function initialize(string memory _name, string memory _symbol, address _ownerAddr, address _delegate)
        public
    {
        require(_initializedVersion == 0, "ALREADY_INITIALIZED");
        require(_ownerAddr != address(0), "ZERO_ADDRESS");
        require(bytes(_name).length > 0 && bytes(_symbol).length > 0, "EMPTY_NAME_OR_SYMBOL");

        _initializedVersion = 1;
        _owner = _ownerAddr;
        _nameStorage = _name;
        _symbolStorage = _symbol;
        _delegateStorage = _delegate;
    }

    function name() public view returns (string memory) {
        return _nameStorage;
    }

    function symbol() public view returns (string memory) {
        return _symbolStorage;
    }

    function decimals() public pure returns (uint8) {
        return 6;
    }

    function version() public pure returns (string memory) {
        return "1.1.0";
    }

    function vault(address _asset) external view returns (address) {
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
        require(bytes(_name).length > 0 && bytes(_symbol).length > 0, "EMPTY_NAME_OR_SYMBOL");
        _nameStorage = _name;
        _symbolStorage = _symbol;
        emit NameAndSymbolUpdated(_name, _symbol, _version);
    }

    function manage(address target, bytes calldata data, uint256 value)
        external
        requiresAuth
        returns (bytes memory result)
    {
        result = target.functionCallWithValue(data, value);
    }

    function manage(address[] calldata targets, bytes[] calldata data, uint256[] calldata values)
        external
        requiresAuth
        returns (bytes[] memory results)
    {
        uint256 targetsLength = targets.length;
        results = new bytes[](targetsLength);
        for (uint256 i; i < targetsLength; ++i) {
            results[i] = targets[i].functionCallWithValue(data[i], values[i]);
        }
    }

    function enter(address from, address asset, uint256 assetAmount, address to, uint256 shareAmount)
        external
        requiresAuth
    {
        if (assetAmount > 0) asset.safeTransferFrom(from, address(this), assetAmount);
        _mint(to, shareAmount);
        emit Enter(from, asset, assetAmount, to, shareAmount);
    }

    function exit(address to, address asset, uint256 assetAmount, address from, uint256 shareAmount)
        external
        requiresAuth
    {
        _burn(from, shareAmount);
        if (assetAmount > 0) asset.safeTransfer(to, assetAmount);
        emit Exit(to, asset, assetAmount, from, shareAmount);
    }

    function setBeforeTransferHook(address _hook) external requiresAuth {
        _getNestShareOFTStorage().hook = _hook;
    }

    function hook() public view returns (address) {
        return _getNestShareOFTStorage().hook;
    }

    function _callBeforeTransfer(address from) internal view {
        address beforeTransferHook = _getNestShareOFTStorage().hook;
        if (beforeTransferHook != address(0)) {
            (bool success,) = beforeTransferHook.call(abi.encodeWithSignature("beforeTransfer(address)", from));
            require(success, "HOOK_CALL_FAILED");
        }
    }

    function _update(address from, address to, uint256 value) internal {
        if (from != address(0)) {
            _callBeforeTransfer(from);
        }
        _transfer(from, to, value);
    }

    function totalSupply() public view returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) public view returns (uint256) {
        return _balances[account];
    }

    function transfer(address to, uint256 value) public returns (bool) {
        _update(msg.sender, to, value);
        return true;
    }

    function allowance(address owner, address spender) public view returns (uint256) {
        return _allowances[owner][spender];
    }

    function approve(address spender, uint256 value) public returns (bool) {
        _allowances[msg.sender][spender] = value;
        emit Approval(msg.sender, spender, value);
        return true;
    }

    function transferFrom(address from, address to, uint256 value) public returns (bool) {
        uint256 allowed = _allowances[from][msg.sender];
        if (allowed != type(uint256).max) {
            require(allowed >= value, "INSUFFICIENT_ALLOWANCE");
            _allowances[from][msg.sender] = allowed - value;
        }
        _update(from, to, value);
        return true;
    }

    function _mint(address to, uint256 value) internal {
        _totalSupply += value;
        _balances[to] += value;
        emit Transfer(address(0), to, value);
    }

    function _burn(address from, uint256 value) internal {
        require(_balances[from] >= value, "INSUFFICIENT_BALANCE");
        _balances[from] -= value;
        _totalSupply -= value;
        emit Transfer(from, address(0), value);
    }

    function _transfer(address from, address to, uint256 value) internal {
        require(_balances[from] >= value, "INSUFFICIENT_BALANCE");
        _balances[from] -= value;
        _balances[to] += value;
        emit Transfer(from, to, value);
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

    function isValidSignature(bytes32 _hash, bytes memory _signature) external view returns (bytes4) {
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();

        if (!$.signatureChecker[msg.sender]) return 0xffffffff;

        address signer = $.strategistSigner;
        if (signer == address(0)) return 0xffffffff;

        bytes32 wrapped = keccak256(abi.encodePacked(
            bytes2(0x1901),
            _domainSeparatorV4(),
            keccak256(abi.encode(NEST_MESSAGE_TYPEHASH, _hash))
        ));

        (address recovered, uint8 err) = _tryRecover(wrapped, _signature);
        if (err == 0 && recovered == signer) {
            return 0x1626ba7e;
        }
        return 0xffffffff;
    }

    function _tryRecover(bytes32 hash, bytes memory signature) internal pure returns (address, uint8) {
        if (signature.length != 65) return (address(0), 1);
        bytes32 r;
        bytes32 s;
        uint8 v;
        assembly {
            r := mload(add(signature, 0x20))
            s := mload(add(signature, 0x40))
            v := byte(0, mload(add(signature, 0x60)))
        }
        if (uint256(s) > 0x7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF5D576E7357A4501DDFE92F46681B20A0) {
            return (address(0), 1);
        }
        if (v != 27 && v != 28) return (address(0), 1);
        address signer = ecrecover(hash, v, r, s);
        if (signer == address(0)) return (address(0), 1);
        return (signer, 0);
    }

    function _domainSeparatorV4() internal view returns (bytes32) {
        return keccak256(abi.encode(
            keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"),
            keccak256(bytes(_nameStorage)),
            keccak256(bytes("1")),
            block.chainid,
            address(this)
        ));
    }

    function supportsInterface(bytes4 _interfaceId) public pure returns (bool) {
        return _interfaceId == 0x5c2b7a7c || _interfaceId == 0x01ffc9a7
            || _interfaceId == 0x36372b07 || _interfaceId == 0x1626ba7e;
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function transferOwnership(address newOwner) public requiresAuth {
        require(newOwner != address(0), "ZERO_ADDRESS");
        _pendingOwner = newOwner;
    }

    function acceptOwnership() public {
        require(msg.sender == _pendingOwner, "NOT_PENDING_OWNER");
        address oldOwner = _owner;
        _owner = _pendingOwner;
        _pendingOwner = address(0);
        emit OwnershipTransferred(oldOwner, _owner);
    }

    function renounceOwnership() public view requiresAuth {
        revert("RENOUNCE_OWNERSHIP_DISABLED");
    }

    modifier requiresAuth() {
        require(msg.sender == _owner, "UNAUTHORIZED");
        _;
    }

    modifier reinitializer(uint64 version) {
        require(_initializedVersion < version, "ALREADY_INITIALIZED");
        _initializedVersion = version;
        _;
    }
}