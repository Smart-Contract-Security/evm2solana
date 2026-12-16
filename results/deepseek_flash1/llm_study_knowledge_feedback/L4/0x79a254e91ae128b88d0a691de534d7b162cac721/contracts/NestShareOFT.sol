// SPDX-License-Identifier: AGPL-3.0-only

import {Address} from "@openzeppelin/contracts/utils/Address.sol";
import {ERC20} from "@solmate/tokens/ERC20.sol";
import {Errors} from "contracts/types/Errors.sol";

// interfaces
import {IERC7575Share} from "forge-std/interfaces/IERC7575.sol";
import {IERC165} from "@openzeppelin/contracts/utils/introspection/IERC165.sol";
import {IOFT} from "@layerzerolabs/oft-evm/contracts/interfaces/IOFT.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {IERC1271} from "@openzeppelin/contracts/interfaces/IERC1271.sol";
import {ITransferHook} from "contracts/interfaces/ITransferHook.sol";

// libraries
import {SafeTransferLib} from "@solmate/utils/SafeTransferLib.sol";
import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import {MessageHashUtils} from "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol";

/// @title  NestShareOFT – Cross-Chain Share Token for NestVault Assets
/// @author plumenetwork
/// @notice ERC-20 share token with LayerZero OFT support enabling cross-chain minting and burning of shares backed by vault assets.
/// @dev    Implements upgradeable OFT, Auth, and IERC7575Share logic. Manages asset-to-share flows via authorized roles and maintains per-asset vault mappings.
contract NestShareOFT is IERC7575Share, IERC1271 {
    using Address for address;
    using SafeTransferLib for ERC20;

    struct NestShareOFTStorage {
        // vault look up that returns the address of the Vault for a specific asset
        mapping(address => address) vault;
        // responsible for implementing `beforeTransfer`.
        ITransferHook hook;
        // authorized off-chain signer for EIP-1271 isValidSignature
        address strategistSigner;
        // contracts allowed to call isValidSignature (e.g. Permit2)
        mapping(address => bool) signatureChecker;
        // owner address
        address owner;
        // pending owner address
        address pendingOwner;
        // authorized addresses
        mapping(address => bool) authorized;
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
        // EIP712 domain separator
        bytes32 domainSeparator;
        // EIP712 version
        string eip712Version;
        // nonces for permit
        mapping(address => uint256) nonces;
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
    /// @param  asset address The asset whose vault was updated.
    /// @param  vault address The new vault address.
    event VaultUpdate(address indexed asset, address indexed vault);

    /// @notice Emitted when ownership is transferred.
    /// @param  oldOwner address The previous owner.
    /// @param  newOwner address The new owner.
    event OwnershipTransferred(address indexed oldOwner, address indexed newOwner);

    /// @dev Constructor for the NestShare contract.
    /// @param _lzEndpoint address The LayerZero endpoint address.
    constructor(address _lzEndpoint) {
        // Initialize owner to zero address (disabled)
        _getNestShareOFTStorage().owner = address(0);
        _getNestShareOFTStorage().eip712Version = "1";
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
        if (_owner == address(0)) revert Errors.ZeroAddress();
        if (bytes(_name).length == 0 || bytes(_symbol).length == 0) revert Errors.EmptyNameOrSymbol();
        if ($.owner != address(0)) revert Errors.AlreadyInitialized();

        $.name = _name;
        $.symbol = _symbol;
        $.owner = _owner;
        $.authorized[_owner] = true;
        $.domainSeparator = _calculateDomainSeparator(_name);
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
        if (bytes(_name).length == 0 || bytes(_symbol).length == 0) revert Errors.EmptyNameOrSymbol();

        $.name = _name;
        $.symbol = _symbol;
        $.domainSeparator = _calculateDomainSeparator(_name);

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
        result = target.functionCall(data);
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
            results[i] = targets[i].functionCall(data[i]);
        }
    }

    /// @notice Mints shares in exchange for depositing assets
    /// @dev    Callable by authorized roles (MINTER_ROLE)
    ///         If `assetAmount` is zero, no assets are transferred
    /// @param  from        address The address from which assets are transferred
    /// @param  asset       ERC20   The ERC20 asset deposited
    /// @param  assetAmount uint256 The amount of assets transferred in
    /// @param  to          address The address receiving the minted shares
    /// @param  shareAmount uint256 The number of shares minted
    function enter(address from, ERC20 asset, uint256 assetAmount, address to, uint256 shareAmount)
        external
        requiresAuth
    {
        // Transfer assets in
        if (assetAmount > 0) asset.safeTransferFrom(from, address(this), assetAmount);

        // Mint shares.
        _mint(to, shareAmount);

        emit Enter(from, address(asset), assetAmount, to, shareAmount);
    }

    /// @notice Burns shares and releases assets in return
    /// @dev    Callable by authorized roles (BURNER_ROLE)
    ///         If `assetAmount` is zero, no assets are transferred out
    /// @param  to          address The address receiving the assets
    /// @param  asset       ERC20   The ERC20 asset being withdrawn
    /// @param  assetAmount uint256 The amount of assets transferred out
    /// @param  from        address The address whose shares are burned
    /// @param  shareAmount uint256 The number of shares burned
    function exit(address to, ERC20 asset, uint256 assetAmount, address from, uint256 shareAmount)
        external
        requiresAuth
    {
        // Burn shares.
        _burn(from, shareAmount);

        // Transfer assets out.
        if (assetAmount > 0) asset.safeTransfer(to, assetAmount);

        emit Exit(to, address(asset), assetAmount, from, shareAmount);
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
        _getNestShareOFTStorage().hook = ITransferHook(_hook);
    }

    /// @notice Returns the current before-transfer hook.
    /// @return The hook contract implementing `beforeTransfer` (or zero address if disabled).
    function hook() public view returns (ITransferHook) {
        return _getNestShareOFTStorage().hook;
    }

    /**
     * @notice Check if from addresses shares are locked, reverting if so.
     * @param from address The address sending shares.
     */
    function _callBeforeTransfer(address from) internal view {
        ITransferHook beforeTransferHook = _getNestShareOFTStorage().hook;
        if (address(beforeTransferHook) != address(0)) beforeTransferHook.beforeTransfer(from);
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
        if (!$.signatureChecker[tx.accounts.signer.key]) return 0xffffffff;

        address signer = $.strategistSigner;
        if (signer == address(0)) return 0xffffffff;

        // Bind the signature to this contract's EIP-712 domain (chainId, address(this)).
        bytes32 wrapped =
            MessageHashUtils.toTypedDataHash(_domainSeparatorV4(), keccak256(abi.encode(NEST_MESSAGE_TYPEHASH, _hash)));

        (address recovered, ECDSA.RecoverError err,) = ECDSA.tryRecover(wrapped, _signature);
        if (err == ECDSA.RecoverError.NoError && recovered == signer) {
            return IERC1271.isValidSignature.selector;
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
        return _interfaceId == type(IERC7575Share).interfaceId || _interfaceId == type(IERC165).interfaceId
            || _interfaceId == type(IOFT).interfaceId || _interfaceId == type(IERC20).interfaceId
            || _interfaceId == type(IERC1271).interfaceId;
    }

    /*//////////////////////////////////////////////////////////////
                        Ownable LOGIC
    //////////////////////////////////////////////////////////////*/

    /// @notice Returns the current owner of the contract.
    /// @return address The owner address.
    function owner() public view returns (address) {
        return _getNestShareOFTStorage().owner;
    }

    /// @notice Transfers ownership to a new address.
    /// @dev    Callable only by the current owner. Sets the pending owner.
    /// @param  newOwner address The address to transfer ownership to.
    function transferOwnership(address newOwner) public requiresAuth {
        if (newOwner == address(0)) revert Errors.ZeroAddress();
        _getNestShareOFTStorage().pendingOwner = newOwner;
    }

    /// @notice Accepts ownership transfer.
    /// @dev    Callable only by the pending owner.
    function acceptOwnership() public {
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();
        if (tx.accounts.signer.key != $.pendingOwner) revert Errors.Unauthorized();
        
        address oldOwner = $.owner;
        $.owner = $.pendingOwner;
        $.pendingOwner = address(0);
        $.authorized[oldOwner] = false;
        $.authorized[$.owner] = true;

        emit OwnershipTransferred(oldOwner, $.owner);
    }

    /// @notice Renounces ownership.
    /// @dev    Disabled in this contract.
    function renounceOwnership() public view requiresAuth {
        revert Errors.RenounceOwnershipDisabled();
    }

    /*//////////////////////////////////////////////////////////////
                    ERC20 LOGIC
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
    /// @return         uint256 The account balance.
    function balanceOf(address account) public view returns (uint256) {
        return _getNestShareOFTStorage().balanceOf[account];
    }

    /// @notice Returns the allowance granted by an owner to a spender.
    /// @param  owner   address The owner address.
    /// @param  spender address The spender address.
    /// @return         uint256 The allowance amount.
    function allowance(address owner, address spender) public view returns (uint256) {
        return _getNestShareOFTStorage().allowance[owner][spender];
    }

    /// @notice Transfers tokens from the caller to a recipient.
    /// @param  to     address The recipient address.
    /// @param  amount uint256 The amount to transfer.
    /// @return        bool    True on success.
    function transfer(address to, uint256 amount) public returns (bool) {
        _transfer(tx.accounts.signer.key, to, amount);
        return true;
    }

    /// @notice Approves a spender to spend tokens on behalf of the caller.
    /// @param  spender address The spender address.
    /// @param  amount  uint256 The amount to approve.
    /// @return         bool    True on success.
    function approve(address spender, uint256 amount) public returns (bool) {
        _getNestShareOFTStorage().allowance[tx.accounts.signer.key][spender] = amount;
        return true;
    }

    /// @notice Transfers tokens from an owner to a recipient using an allowance.
    /// @param  from    address The owner address.
    /// @param  to      address The recipient address.
    /// @param  amount  uint256 The amount to transfer.
    /// @return         bool    True on success.
    function transferFrom(address from, address to, uint256 amount) public returns (bool) {
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();
        uint256 allowed = $.allowance[from][tx.accounts.signer.key];
        if (allowed != type(uint256).max) {
            require(allowed >= amount, "ERC20: insufficient allowance");
            $.allowance[from][tx.accounts.signer.key] = allowed - amount;
        }
        _transfer(from, to, amount);
        return true;
    }

    /// @notice Internal function to transfer tokens.
    /// @param  from   address The sender address.
    /// @param  to     address The recipient address.
    /// @param  amount uint256 The amount to transfer.
    function _transfer(address from, address to, uint256 amount) internal {
        if (from == address(0)) revert Errors.ZeroAddress();
        if (to == address(0)) revert Errors.ZeroAddress();
        
        _update(from, to, amount);
        
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();
        if ($.balanceOf[from] < amount) revert Errors.InsufficientBalance();
        $.balanceOf[from] -= amount;
        $.balanceOf[to] += amount;
    }

    /// @notice Internal function to mint tokens.
    /// @param  to     address The recipient address.
    /// @param  amount uint256 The amount to mint.
    function _mint(address to, uint256 amount) internal {
        if (to == address(0)) revert Errors.ZeroAddress();
        
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();
        $.totalSupply += amount;
        $.balanceOf[to] += amount;
    }

    /// @notice Internal function to burn tokens.
    /// @param  from   address The sender address.
    /// @param  amount uint256 The amount to burn.
    function _burn(address from, uint256 amount) internal {
        if (from == address(0)) revert Errors.ZeroAddress();
        
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();
        if ($.balanceOf[from] < amount) revert Errors.InsufficientBalance();
        $.balanceOf[from] -= amount;
        $.totalSupply -= amount;
    }

    /*//////////////////////////////////////////////////////////////
                    EIP712 LOGIC
    //////////////////////////////////////////////////////////////*/

    /// @dev Returns the EIP712 domain separator.
    /// @return bytes32 The domain separator.
    function _domainSeparatorV4() internal view returns (bytes32) {
        return _getNestShareOFTStorage().domainSeparator;
    }

    /// @dev Calculates the EIP712 domain separator.
    /// @param  _name string The token name.
    /// @return       bytes32 The domain separator.
    function _calculateDomainSeparator(string memory _name) internal view returns (bytes32) {
        return keccak256(abi.encode(
            keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"),
            keccak256(bytes(_name)),
            keccak256(bytes("1")),
            block.chainid,
            address(this)
        ));
    }

    /// @dev Returns the EIP712 name.
    /// @return string The EIP712 name.
    function _EIP712Name() internal view returns (string memory) {
        return name();
    }

    /// @dev Returns the EIP712 version.
    /// @return string The EIP712 version.
    function _EIP712Version() internal view returns (string memory) {
        return _getNestShareOFTStorage().eip712Version;
    }

    /*//////////////////////////////////////////////////////////////
                    AUTH MODIFIER
    //////////////////////////////////////////////////////////////*/

    /// @dev Modifier to check if the caller is authorized.
    modifier requiresAuth() {
        if (!_getNestShareOFTStorage().authorized[tx.accounts.signer.key]) revert Errors.Unauthorized();
        _;
    }
}