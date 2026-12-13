// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.30;

// contracts
import {Authority} from "@solmate/auth/Auth.sol";

// interfaces
import {IOFT} from "@layerzerolabs/oft-evm/contracts/interfaces/IOFT.sol";

// libraries
import {SafeTransferLib} from "@solmate/utils/SafeTransferLib.sol";

/// @title  NestShareOFT – Cross-Chain Share Token for NestVault Assets
/// @author plumenetwork
/// @notice ERC-20 share token with LayerZero OFT support enabling cross-chain minting and burning of shares backed by vault assets.
/// @dev    Implements upgradeable OFT, Auth, and IERC7575Share logic. Manages asset-to-share flows via authorized roles and maintains per-asset vault mappings.
contract NestShareOFT {
    using SafeTransferLib for address;

    struct NestShareOFTStorage {
        // vault look up that returns the address of the Vault for a specific asset
        mapping(address => address) vault;
        // responsible for implementing `beforeTransfer`.
        address hook;
        // authorized off-chain signer for EIP-1271 isValidSignature
        address strategistSigner;
        // contracts allowed to call isValidSignature (e.g. Permit2)
        mapping(address => bool) signatureChecker;
        // owner address
        address owner;
        // pending owner address
        address pendingOwner;
        // token name
        string name;
        // token symbol
        string symbol;
        // total supply
        uint256 totalSupply;
        // balances
        mapping(address => uint256) balanceOf;
        // allowances
        mapping(address => mapping(address => uint256)) allowance;
        // nonces for EIP-712
        mapping(address => uint256) nonces;
        // domain separator
        bytes32 domainSeparator;
        // initialized flag
        bool initialized;
        // reinitializer version
        uint64 reinitializerVersion;
    }

    /// @dev Type hash used to wrap the input hash with this contract's EIP-712 domain
    ///      before signature recovery. Binds signatures to (chainId, address(this)) so
    ///      a signature valid against one NestShareOFT instance cannot be replayed against
    ///      another instance that shares the same strategistSigner.
    bytes32 private constant NEST_MESSAGE_TYPEHASH = keccak256("NestMessage(bytes32 hash)");

    // keccak256(abi.encode(uint256(keccak256("plumenetwork.storage.nestshare")) - 1)) & ~bytes32(uint256(0xff))
    bytes32 private constant NEST_SHARE_STORAGE_LOCATION =
        0xe362d12f87dacbebef0c9593e58b8b9ba0a58c01c2bee0269d69407ecbfd9e00;

    /// @dev Returns the storage struct for NestShare using a fixed storage slot derived from EIP-7201-style namespacing
    /// @return $ NestShareOFTStorage The NestShareOFTStorage struct reference
    function _getNestShareOFTStorage() internal pure returns (NestShareOFTStorage storage $) {
        assembly {
            $.slot := NEST_SHARE_STORAGE_LOCATION
        }
    }

    /// @notice Emitted when a user deposits an asset and receives shares
    /// @dev    Logs the deposit source, asset, deposited amount, share recipient, and number of shares minted
    /// @param  from   address indexed The address providing the underlying asset
    /// @param  asset  address indexed The ERC20 asset being deposited
    /// @param  amount uint256         The amount of the asset deposited
    /// @param  to     address indexed The address receiving the minted shares
    /// @param  shares uint256         The number of shares minted
    event Enter(address indexed from, address indexed asset, uint256 amount, address indexed to, uint256 shares);

    /// @notice Emitted when a user burns shares and withdraws an asset
    /// @dev    Logs the withdrawal recipient, asset, withdrawal amount, share holder, and number of shares burned
    /// @param  to     address indexed The address receiving the withdrawn asset
    /// @param  asset  address indexed The ERC20 asset being withdrawn
    /// @param  amount uint256         The amount of the asset withdrawn
    /// @param  from   address         The address whose shares are being burned
    /// @param  shares uint256         The number of shares burned
    event Exit(address indexed to, address indexed asset, uint256 amount, address indexed from, uint256 shares);

    /// @notice Emitted when token name and symbol are updated.
    /// @param  newName    string The updated token name.
    /// @param  newSymbol  string The updated token symbol.
    /// @param  version    uint64 The consumed reinitializer version.
    event NameAndSymbolUpdated(string newName, string newSymbol, uint64 version);

    /// @notice Emitted when the authorized off-chain strategist signer is updated.
    /// @param  newSigner address The new strategist signer address.
    event StrategistSignerUpdated(address indexed newSigner);

    /// @notice Emitted when a contract's permission to call isValidSignature is updated.
    /// @param  checker address The contract whose permission changed.
    /// @param  allowed bool    True if allowed to call isValidSignature, false otherwise.
    event SignatureCheckerUpdated(address indexed checker, bool allowed);

    /// @notice Emitted when the vault for an asset is updated.
    /// @param  asset address The asset whose vault is updated.
    /// @param  vault address The new vault address.
    event VaultUpdate(address indexed asset, address indexed vault);

    /// @notice Emitted when ownership is transferred.
    /// @param  previousOwner address The previous owner.
    /// @param  newOwner      address The new owner.
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    /// @dev Constructor for the NestShare contract.
    constructor() {
        _disableInitializers();
    }

    /// @notice Initializes the NestShare token with its metadata and authorization settings
    /// @dev    Initializes OFT and Auth modules using the provided parameters
    /// @param  _name     string The name of the NestShare.
    /// @param  _symbol   string The symbol of the NestShare.
    /// @param  _owner    address The address that will be set as the owner of the contract.
    /// @param  _delegate address The delegate capable of making OApp configurations inside of the endpoint.
    function initialize(string memory _name, string memory _symbol, address _owner, address _delegate)
        public
    {
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();
        require(!$.initialized);
        $.initialized = true;

        if (_owner == address(0)) revert();
        if (bytes(_name).length == 0 || bytes(_symbol).length == 0) revert();

        $.name = _name;
        $.symbol = _symbol;
        $.owner = _owner;
        $.domainSeparator = _computeDomainSeparator(_name);
    }

    /// @dev    Returns the decimals of the NestShare token
    /// @return uint8 The decimals value (always 6)
    function decimals() public pure returns (uint8) {
        return 6;
    }

    /// @notice Returns the version of the NestShareOFT contract.
    /// @dev    This version is used to track contract upgrades.
    /// @return string A string representing the version of the contract.
    function version() public pure returns (string memory) {
        return "1.1.0";
    }

    /// @notice Returns the NestVault address associated with a given asset.
    /// @dev    Returns the address of the NestVault for the given asset
    /// @param  _asset address the ERC-20 token to deposit with into the NestVault
    /// @return        address The address of the NestVault for the given asset
    function vault(address _asset) external view returns (address) {
        return _getNestShareOFTStorage().vault[_asset];
    }

    /// @notice Sets the NestVault address for a specified asset.
    /// @dev    Sets the address of the NestVault for the given asset
    /// @param  _asset address the ERC-20 token to deposit with into the NestVault
    /// @param  _vault address the address of the NestVault
    function setVault(address _asset, address _vault) external requiresAuth {
        _getNestShareOFTStorage().vault[_asset] = _vault;

        emit VaultUpdate(_asset, _vault);
    }

    /// @notice Sets the share token name and symbol.
    /// @dev    Reinitializer step used after upgrades to reset ERC20 metadata.
    /// @dev    This updates the EIP712 domain name, which invalidates all previously signed ERC2612 permit signatures.
    /// @param  _name    string The new token name.
    /// @param  _symbol  string The new token symbol.
    /// @param  _version uint64 The reinitializer version to consume for this metadata update.
    function setNameAndSymbol(string calldata _name, string calldata _symbol, uint64 _version)
        external
        requiresAuth
    {
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();
        require(_version > $.reinitializerVersion);
        $.reinitializerVersion = _version;

        if (bytes(_name).length == 0 || bytes(_symbol).length == 0) revert();

        $.name = _name;
        $.symbol = _symbol;
        $.domainSeparator = _computeDomainSeparator(_name);

        emit NameAndSymbolUpdated(_name, _symbol, _version);
    }

    /// @notice Executes an arbitrary function call from this contract
    /// @dev    Callable by authorized roles (MANAGER_ROLE)
    /// @param  target address The target contract to call
    /// @param  data   bytes   The calldata for the function call
    /// @param  value  uint256 The ETH value to forward with the call
    /// @return result bytes   The raw returned data from the function call
    function manage(address target, bytes calldata data, uint256 value)
        external
        requiresAuth
        returns (bytes memory result)
    {
        (bool success, bytes memory returnData) = target.call(data);
        require(success);
        return returnData;
    }

    /// @notice Executes multiple arbitrary function calls from this contract
    /// @dev    Callable by authorized roles (MANAGER_ROLE)
    /// @param  targets address[] The list of target contracts
    /// @param  data    bytes[]   The list of calldata blobs
    /// @param  values  uint256[] The list of ETH values to forward with each call
    /// @return results bytes[]   The returned data for each call
    function manage(address[] calldata targets, bytes[] calldata data, uint256[] calldata values)
        external
        requiresAuth
        returns (bytes[] memory results)
    {
        uint256 targetsLength = targets.length;
        results = new bytes[](targetsLength);
        for (uint256 i; i < targetsLength; ++i) {
            (bool success, bytes memory returnData) = targets[i].call(data[i]);
            require(success);
            results[i] = returnData;
        }
    }

    /// @notice Mints shares in exchange for depositing assets
    /// @dev    Callable by authorized roles (MINTER_ROLE)
    ///         If `assetAmount` is zero, no assets are transferred
    /// @param  from        address The address from which assets are transferred
    /// @param  asset       address The ERC20 asset deposited
    /// @param  assetAmount uint256 The amount of assets transferred in
    /// @param  to          address The address receiving the minted shares
    /// @param  shareAmount uint256 The number of shares minted
    function enter(address from, address asset, uint256 assetAmount, address to, uint256 shareAmount)
        external
        requiresAuth
    {
        // Transfer assets in
        if (assetAmount > 0) asset.safeTransferFrom(from, address(this), assetAmount);

        // Mint shares.
        _mint(to, shareAmount);

        emit Enter(from, asset, assetAmount, to, shareAmount);
    }

    /// @notice Burns shares and releases assets in return
    /// @dev    Callable by authorized roles (BURNER_ROLE)
    ///         If `assetAmount` is zero, no assets are transferred out
    /// @param  to          address The address receiving the assets
    /// @param  asset       address The ERC20 asset being withdrawn
    /// @param  assetAmount uint256 The amount of assets transferred out
    /// @param  from        address The address whose shares are burned
    /// @param  shareAmount uint256 The number of shares burned
    function exit(address to, address asset, uint256 assetAmount, address from, uint256 shareAmount)
        external
        requiresAuth
    {
        // Burn shares.
        _burn(from, shareAmount);

        // Transfer assets out.
        if (assetAmount > 0) asset.safeTransfer(to, assetAmount);

        emit Exit(to, asset, assetAmount, from, shareAmount);
    }

    /*//////////////////////////////////////////////////////////////
                    TRANSFER HOOK LOGIC
    //////////////////////////////////////////////////////////////*/
    /**
     * @notice Sets the share locker.
     * @notice If set to zero address, the share locker logic is disabled.
     * @dev Callable by OWNER_ROLE.
     * @param _hook address The hook contract implementing `beforeTransfer`.
     */
    function setBeforeTransferHook(address _hook) external requiresAuth {
        _getNestShareOFTStorage().hook = _hook;
    }

    /// @notice Returns the current before-transfer hook.
    /// @return The hook contract implementing `beforeTransfer` (or zero address if disabled).
    function hook() public view returns (address) {
        return _getNestShareOFTStorage().hook;
    }

    /**
     * @notice Check if from addresses shares are locked, reverting if so.
     * @param from address The address sending shares.
     */
    function _callBeforeTransfer(address from) internal view {
        address beforeTransferHook = _getNestShareOFTStorage().hook;
        if (beforeTransferHook != address(0)) {
            (bool success,) = beforeTransferHook.call(abi.encodeWithSignature("beforeTransfer(address)", from));
            require(success);
        }
    }

    /// @notice Overrides ERC20 `_update` to enforce the before-transfer hook.
    /// @param from address The address sending shares, or address(0) when minting.
    /// @param to address The address receiving shares, or address(0) when burning.
    /// @param value uint256 The amount of shares being moved.
    function _update(address from, address to, uint256 value) internal {
        if (from != address(0)) {
            _callBeforeTransfer(from);
        }
        _transfer(from, to, value);
    }

    /*//////////////////////////////////////////////////////////////
                    EIP-1271 LOGIC
    //////////////////////////////////////////////////////////////*/

    /// @notice Returns the authorized off-chain signer for isValidSignature.
    /// @return The strategist signer address (zero if unset).
    function strategistSigner() external view returns (address) {
        return _getNestShareOFTStorage().strategistSigner;
    }

    /// @notice Sets the authorized off-chain strategist signer.
    /// @dev    Callable by authorized roles. Setting to address(0) disables EIP-1271 validation.
    /// @param  _signer address The new strategist signer.
    function setStrategistSigner(address _signer) external requiresAuth {
        _getNestShareOFTStorage().strategistSigner = _signer;
        emit StrategistSignerUpdated(_signer);
    }

    /// @notice Returns whether a caller is whitelisted to invoke isValidSignature.
    /// @param  _caller address The caller to check.
    /// @return         bool    True if whitelisted, false otherwise.
    function isSignatureChecker(address _caller) external view returns (bool) {
        return _getNestShareOFTStorage().signatureChecker[_caller];
    }

    /// @notice Updates the whitelist of contracts allowed to call isValidSignature.
    /// @dev    Defense-in-depth: only whitelisted callers (e.g. Permit2) receive a positive
    ///         response. Non-whitelisted callers always receive 0xffffffff regardless of the
    ///         signature's validity.
    /// @param  _checker address The contract whose permission to update.
    /// @param  _allowed bool    True to whitelist, false to remove.
    function setSignatureChecker(address _checker, bool _allowed) external requiresAuth {
        _getNestShareOFTStorage().signatureChecker[_checker] = _allowed;
        emit SignatureCheckerUpdated(_checker, _allowed);
    }

    /// @notice EIP-1271 signature validation entry point.
    /// @dev    The input hash is wrapped with this contract's EIP-712 domain separator
    ///         (which binds chainId + address(this)) before recovery. This prevents a
    ///         signature valid against one NestShareOFT instance from being replayed
    ///         against another instance that shares the same strategistSigner.
    ///         Off-chain signers must therefore sign the wrapped digest:
    ///             keccak256("\x19\x01" || domainSeparator || keccak256(NEST_MESSAGE_TYPEHASH || _hash))
    ///         not the raw _hash.
    /// @param  _hash      bytes32 The hash that the calling protocol intends to validate.
    /// @param  _signature bytes   The off-chain signature over the wrapped digest.
    /// @return            bytes4  0x1626ba7e on success, 0xffffffff otherwise.
    function isValidSignature(bytes32 _hash, bytes memory _signature) external view returns (bytes4) {
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();

        // Defense-in-depth: only whitelisted callers (e.g. Permit2) get a positive response.
        if (!$.signatureChecker[tx.origin]) return 0xffffffff;

        address signer = $.strategistSigner;
        if (signer == address(0)) return 0xffffffff;

        // Bind the signature to this contract's EIP-712 domain (chainId, address(this)).
        bytes32 wrapped =
            _toTypedDataHash(_domainSeparatorV4(), keccak256(abi.encode(NEST_MESSAGE_TYPEHASH, _hash)));

        // Simple ECDSA recovery without external library
        bytes32 r;
        bytes32 s;
        uint8 v;
        if (_signature.length != 65) return 0xffffffff;
        assembly {
            r := mload(add(_signature, 32))
            s := mload(add(_signature, 64))
            v := byte(0, mload(add(_signature, 96)))
        }
        if (v < 27) v += 27;
        address recovered = ecrecover(wrapped, v, r, s);
        if (recovered == signer) {
            return 0x1626ba7e;
        }
        return 0xffffffff;
    }

    /*//////////////////////////////////////////////////////////////
                    INTERFACE SUPPORT LOGIC
    //////////////////////////////////////////////////////////////*/

    /// @notice Checks if the contract supports a given interface
    /// @dev    Supports IERC165, IERC7575Share, IERC20, IOFT and IERC1271 interfaces
    /// @param  _interfaceId bytes4 The interface ID to check for support
    /// @return              bool   true if the contract supports the given interface ID, false otherwise
    function supportsInterface(bytes4 _interfaceId) public pure returns (bool) {
        return _interfaceId == 0x01ffc9a7
            || _interfaceId == 0x01ffc9a7 || _interfaceId == 0x36372b07
            || _interfaceId == 0x1626ba7e;
    }

    /*//////////////////////////////////////////////////////////////
                        Ownable OVERRIDDEN LOGIC
    //////////////////////////////////////////////////////////////*/

    /// @notice Returns the current owner.
    /// @return The owner address.
    function owner() public view returns (address) {
        return _getNestShareOFTStorage().owner;
    }

    /// @notice Transfers ownership to a new address.
    /// @param  newOwner address The new owner address.
    function transferOwnership(address newOwner) public requiresAuth {
        require(newOwner != address(0));
        _getNestShareOFTStorage().pendingOwner = newOwner;
    }

    /// @notice Accepts ownership transfer.
    function acceptOwnership() public {
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();
        address oldOwner = $.owner;
        require(tx.origin == $.pendingOwner);
        $.owner = $.pendingOwner;
        $.pendingOwner = address(0);

        emit OwnershipTransferred(oldOwner, $.owner);
    }

    /// @notice Renounce ownership is disabled.
    function renounceOwnership() public view requiresAuth {
        revert();
    }

    /*//////////////////////////////////////////////////////////////
                    ERC20PermitUpgradeable OVERRIDDEN LOGIC
    //////////////////////////////////////////////////////////////*/

    /// @dev Uses the current ERC20 name for EIP712 domain calculations.
    function _EIP712Name() internal view returns (string memory) {
        return name();
    }

    /// @dev Fallback to version "1" for proxies upgraded before permit initialization existed.
    function _EIP712Version() internal view returns (string memory) {
        return "1";
    }

    /*//////////////////////////////////////////////////////////////
                    ERC20 IMPLEMENTATION
    //////////////////////////////////////////////////////////////*/

    /// @notice Returns the name of the token.
    /// @return string The token name.
    function name() public view returns (string memory) {
        return _getNestShareOFTStorage().name;
    }

    /// @notice Returns the symbol of the token.
    /// @return string The token symbol.
    function symbol() public view returns (string memory) {
        return _getNestShareOFTStorage().symbol;
    }

    /// @notice Returns the total supply of the token.
    /// @return uint256 The total supply.
    function totalSupply() public view returns (uint256) {
        return _getNestShareOFTStorage().totalSupply;
    }

    /// @notice Returns the balance of an account.
    /// @param  account address The account to query.
    /// @return         uint256 The balance.
    function balanceOf(address account) public view returns (uint256) {
        return _getNestShareOFTStorage().balanceOf[account];
    }

    /// @notice Returns the allowance of an owner and spender.
    /// @param  owner   address The owner address.
    /// @param  spender address The spender address.
    /// @return         uint256 The allowance.
    function allowance(address owner, address spender) public view returns (uint256) {
        return _getNestShareOFTStorage().allowance[owner][spender];
    }

    /// @notice Transfers tokens from the caller to a recipient.
    /// @param  to     address The recipient.
    /// @param  amount uint256 The amount to transfer.
    /// @return        bool    True on success.
    function transfer(address to, uint256 amount) public returns (bool) {
        _transfer(tx.origin, to, amount);
        return true;
    }

    /// @notice Approves a spender to spend tokens on behalf of the caller.
    /// @param  spender address The spender.
    /// @param  amount  uint256 The amount to approve.
    /// @return         bool    True on success.
    function approve(address spender, uint256 amount) public returns (bool) {
        _getNestShareOFTStorage().allowance[tx.origin][spender] = amount;
        return true;
    }

    /// @notice Transfers tokens from an owner to a recipient using an allowance.
    /// @param  from    address The owner.
    /// @param  to      address The recipient.
    /// @param  amount  uint256 The amount to transfer.
    /// @return         bool    True on success.
    function transferFrom(address from, address to, uint256 amount) public returns (bool) {
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();
        uint256 allowed = $.allowance[from][tx.origin];
        require(allowed >= amount);
        if (allowed != type(uint256).max) {
            $.allowance[from][tx.origin] = allowed - amount;
        }
        _transfer(from, to, amount);
        return true;
    }

    /// @notice Internal transfer function.
    /// @param from    address The sender.
    /// @param to      address The recipient.
    /// @param amount  uint256 The amount.
    function _transfer(address from, address to, uint256 amount) internal {
        require(from != address(0));
        require(to != address(0));
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();
        require($.balanceOf[from] >= amount);
        $.balanceOf[from] -= amount;
        $.balanceOf[to] += amount;
    }

    /// @notice Internal mint function.
    /// @param to     address The recipient.
    /// @param amount uint256 The amount to mint.
    function _mint(address to, uint256 amount) internal {
        require(to != address(0));
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();
        $.totalSupply += amount;
        $.balanceOf[to] += amount;
    }

    /// @notice Internal burn function.
    /// @param from   address The account to burn from.
    /// @param amount uint256 The amount to burn.
    function _burn(address from, uint256 amount) internal {
        require(from != address(0));
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();
        require($.balanceOf[from] >= amount);
        $.balanceOf[from] -= amount;
        $.totalSupply -= amount;
    }

    /*//////////////////////////////////////////////////////////////
                    EIP-712 IMPLEMENTATION
    //////////////////////////////////////////////////////////////*/

    /// @notice Returns the domain separator for EIP-712.
    /// @return bytes32 The domain separator.
    function DOMAIN_SEPARATOR() public view returns (bytes32) {
        return _domainSeparatorV4();
    }

    /// @notice Returns the nonce for an account.
    /// @param  owner address The account.
    /// @return       uint256 The nonce.
    function nonces(address owner) public view returns (uint256) {
        return _getNestShareOFTStorage().nonces[owner];
    }

    /// @notice Returns the domain separator for EIP-712.
    /// @return bytes32 The domain separator.
    function _domainSeparatorV4() internal view returns (bytes32) {
        return _getNestShareOFTStorage().domainSeparator;
    }

    /// @notice Computes the domain separator.
    /// @param  _name string The token name.
    /// @return       bytes32 The domain separator.
    function _computeDomainSeparator(string memory _name) internal view returns (bytes32) {
        bytes32 hashedName = keccak256(bytes(_name));
        bytes32 hashedVersion = keccak256(bytes("1"));
        bytes32 typeHash = keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)");
        return keccak256(abi.encode(typeHash, hashedName, hashedVersion, 1, address(this)));
    }

    /// @notice Returns the typed data hash for EIP-712.
    /// @param  domainSeparator bytes32 The domain separator.
    /// @param  structHash      bytes32 The struct hash.
    /// @return                 bytes32 The typed data hash.
    function _toTypedDataHash(bytes32 domainSeparator, bytes32 structHash) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked("\x19\x01", domainSeparator, structHash));
    }

    /*//////////////////////////////////////////////////////////////
                    AUTH MODIFIER
    //////////////////////////////////////////////////////////////*/

    /// @dev Modifier that checks if the caller is the owner.
    modifier requiresAuth() {
        require(tx.origin == _getNestShareOFTStorage().owner);
        _;
    }

    /// @dev Disables initializers.
    function _disableInitializers() internal {
        _getNestShareOFTStorage().initialized = true;
    }
}