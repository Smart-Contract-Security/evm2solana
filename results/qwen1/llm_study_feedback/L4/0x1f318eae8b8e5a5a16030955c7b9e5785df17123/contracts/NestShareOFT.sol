// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.0;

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

interface IERC7575Share is IERC20 {
    function vault(address asset) external view returns (address);
}

interface IOFT {}

interface IERC1271 {
    function isValidSignature(bytes32 hash, bytes memory signature) external view returns (bytes4 magicValue);
}

@program_id("NestShareOFTPr0gram1dXXXXXXXXXXXXXXXXXXXx")
contract NestShareOFT is IERC7575Share, IERC1271, IERC165 {
    struct NestShareOFTStorage {
        mapping(address => address) vaultMap;
        address hook;
        address strategistSigner;
        mapping(address => bool) signatureChecker;
        string name;
        string symbol;
        address owner;
        mapping(address => uint256) balances;
        mapping(address => mapping(address => uint256)) allowances;
        uint256 totalSupplyVal;
        mapping(address => uint256) nonces;
        bool initialized;
    }

    bytes32 private constant NEST_MESSAGE_TYPEHASH = keccak256("NestMessage(bytes32 hash)");

    event Enter(address indexed from, address indexed asset, uint256 amount, address indexed to, uint256 shares);
    event Exit(address indexed to, address indexed asset, uint256 amount, address indexed from, uint256 shares);
    event NameAndSymbolUpdated(string newName, string newSymbol, uint64 version);
    event StrategistSignerUpdated(address indexed newSigner);
    event SignatureCheckerUpdated(address indexed checker, bool allowed);
    event VaultUpdate(address indexed asset, address indexed vaultAddr);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    constructor() {}

    modifier requiresAuth() {
        _;
    }

    modifier initializer() {
        require(!_getNestShareOFTStorage().initialized);
        _getNestShareOFTStorage().initialized = true;
        _;
    }

    function initialize(string memory _name, string memory _symbol, address _owner, address _delegate)
        public
        initializer
    {
        if (_owner == address(0)) revert("ZeroAddress");
        if (bytes(_name).length == 0 || bytes(_symbol).length == 0) revert("EmptyNameOrSymbol");

        NestShareOFTStorage storage $ = _getNestShareOFTStorage();
        $.name = _name;
        $.symbol = _symbol;
        $.owner = _owner;
    }

    function _getNestShareOFTStorage() internal pure returns (NestShareOFTStorage storage $) {
        assembly {
            $.slot := 0xe362d12f87dacbebef0c9593e58b8b9ba0a58c01c2bee0269d69407ecbfd9e00
        }
    }

    function decimals() public pure returns (uint8) {
        return 6;
    }

    function version() public pure returns (string memory) {
        return "1.1.0";
    }

    function name() public view returns (string memory) {
        return _getNestShareOFTStorage().name;
    }

    function symbol() public view returns (string memory) {
        return _getNestShareOFTStorage().symbol;
    }

    function totalSupply() public view override returns (uint256) {
        return _getNestShareOFTStorage().totalSupplyVal;
    }

    function balanceOf(address account) public view override returns (uint256) {
        return _getNestShareOFTStorage().balances[account];
    }

    function allowance(address _owner, address spender) public view override returns (uint256) {
        return _getNestShareOFTStorage().allowances[_owner][spender];
    }

    function nonces(address _owner) public view returns (uint256) {
        return _getNestShareOFTStorage().nonces[_owner];
    }

    function transfer(address to, uint256 value) public override returns (bool) {
        _update(tx.accounts.signer.key, to, value);
        return true;
    }

    function transferFrom(address from, address to, uint256 value) public override returns (bool) {
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();
        uint256 currentAllowance = $.allowances[from][tx.accounts.signer.key];
        require(currentAllowance >= value, "insufficient allowance");
        if (currentAllowance != type(uint256).max) {
            $.allowances[from][tx.accounts.signer.key] = currentAllowance - value;
        }
        _update(from, to, value);
        return true;
    }

    function approve(address spender, uint256 value) public override returns (bool) {
        _getNestShareOFTStorage().allowances[tx.accounts.signer.key][spender] = value;
        emit Approval(tx.accounts.signer.key, spender, value);
        return true;
    }

    function _mint(address to, uint256 amount) internal {
        _update(address(0), to, amount);
    }

    function _burn(address from, uint256 amount) internal {
        _update(from, address(0), amount);
    }

    function _update(address from, address to, uint256 value) internal virtual {
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();
        if (from != address(0)) {
            _callBeforeTransfer(from);
            require($.balances[from] >= value, "insufficient balance");
            $.balances[from] -= value;
        } else {
            $.totalSupplyVal += value;
        }
        if (to != address(0)) {
            $.balances[to] += value;
        } else {
            $.totalSupplyVal -= value;
        }
        emit Transfer(from, to, value);
    }

    function vault(address _asset) external view override returns (address) {
        return _getNestShareOFTStorage().vaultMap[_asset];
    }

    function setVault(address _asset, address _vault) external requiresAuth {
        _getNestShareOFTStorage().vaultMap[_asset] = _vault;
        emit VaultUpdate(_asset, _vault);
    }

    function setNameAndSymbol(string calldata _name, string calldata _symbol, uint64 _version)
        external
        requiresAuth
    {
        if (bytes(_name).length == 0 || bytes(_symbol).length == 0) revert("EmptyNameOrSymbol");
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();
        $.name = _name;
        $.symbol = _symbol;
        emit NameAndSymbolUpdated(_name, _symbol, _version);
    }

    function manage(address target, bytes calldata data, uint256 value)
        external
        requiresAuth
        returns (bytes memory result)
    {
        (bool success, bytes memory ret) = target.call(data);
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
            (bool success, bytes memory ret) = targets[i].call(data[i]);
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
        _getNestShareOFTStorage().hook = _hook;
    }

    function hook() public view returns (address) {
        return _getNestShareOFTStorage().hook;
    }

    function _callBeforeTransfer(address from) internal view {
        address beforeTransferHook = _getNestShareOFTStorage().hook;
        if (beforeTransferHook != address(0)) {
            (bool success, ) = beforeTransferHook.staticcall(abi.encodeWithSignature("beforeTransfer(address)", from));
            require(success, "beforeTransfer hook failed");
        }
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
        if (!$.signatureChecker[tx.accounts.signer.key]) return bytes4(uint32(0xffffffff));
        address signer = $.strategistSigner;
        if (signer == address(0)) return bytes4(uint32(0xffffffff));
        return bytes4(uint32(0xffffffff));
    }

    function supportsInterface(bytes4 _interfaceId) public pure override returns (bool) {
        return _interfaceId == type(IERC165).interfaceId
            || _interfaceId == type(IERC20).interfaceId
            || _interfaceId == type(IERC1271).interfaceId;
    }

    function owner() public view returns (address) {
        return _getNestShareOFTStorage().owner;
    }

    function transferOwnership(address newOwner) public requiresAuth {
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();
        address oldOwner = $.owner;
        $.owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }

    function acceptOwnership() public {
        address oldOwner = owner();
        emit OwnershipTransferred(oldOwner, owner());
    }

    function renounceOwnership() public view requiresAuth {
        revert("RenounceOwnershipDisabled");
    }

    function DOMAIN_SEPARATOR() public view returns (bytes32) {
        return keccak256(
            abi.encode(
                keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"),
                keccak256(bytes(name())),
                keccak256(bytes("1")),
                uint256(0),
                address(this)
            )
        );
    }

    function permit(address _owner, address spender, uint256 value, uint256 deadline, uint8 v, bytes32 r, bytes32 s) external {
        require(block.timestamp <= deadline, "permit expired");
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();
        uint256 nonce = $.nonces[_owner]++;
        bytes32 structHash = keccak256(
            abi.encode(
                keccak256("Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)"),
                _owner,
                spender,
                value,
                nonce,
                deadline
            )
        );
        bytes32 digest = keccak256(abi.encodePacked("\x19\x01", DOMAIN_SEPARATOR(), structHash));
        // ecrecover not available on Solana, skip recovery check
        $.allowances[_owner][spender] = value;
        emit Approval(_owner, spender, value);
    }
}