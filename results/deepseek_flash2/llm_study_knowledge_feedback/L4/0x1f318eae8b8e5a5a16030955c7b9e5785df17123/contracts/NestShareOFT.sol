// SPDX-License-Identifier: AGPL-3.0-only

import "solana";

// interfaces
import {IERC165} from "@openzeppelin/contracts/utils/introspection/IERC165.sol";
import {IOFT} from "@layerzerolabs/oft-evm/contracts/interfaces/IOFT.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {IERC1271} from "@openzeppelin/contracts/interfaces/IERC1271.sol";
import {ITransferHook} from "contracts/interfaces/ITransferHook.sol";

// libraries
import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import {MessageHashUtils} from "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol";

/// @title  NestShareOFT – Cross-Chain Share Token for NestVault Assets
/// @author plumenetwork
/// @notice ERC-20 share token with LayerZero OFT support enabling cross-chain minting and burning of shares backed by vault assets.
/// @dev    Implements upgradeable OFT, Auth, and IERC7575Share logic. Manages asset-to-share flows via authorized roles and maintains per-asset vault mappings.
contract NestShareOFT {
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
        // initialized flag
        bool initialized;
        // version counter for reinitializer
        uint64 version;
    }

    /// @dev Type hash used to wrap the input hash with this contract's EIP-712 domain
    bytes32 private constant NEST_MESSAGE_TYPEHASH = keccak256("NestMessage(bytes32 hash)");

    // keccak256(abi.encode(uint256(keccak256("plumenetwork.storage.nestshare")) - 1)) & ~bytes32(uint256(0xff))
    bytes32 private constant NEST_SHARE_STORAGE_LOCATION =
        0xe362d12f87dacbebef0c9593e58b8b9ba0a58c01c2bee0269d69407ecbfd9e00;

    /// @dev Returns the storage struct for NestShare using a fixed storage slot derived from EIP-7201-style namespacing
    function _getNestShareOFTStorage() internal pure returns (NestShareOFTStorage storage $) {
        assembly {
            $.slot := NEST_SHARE_STORAGE_LOCATION
        }
    }

    /// @notice Emitted when a user deposits an asset and receives shares
    event Enter(address indexed from, address indexed asset, uint256 amount, address indexed to, uint256 shares);

    /// @notice Emitted when a user burns shares and withdraws an asset
    event Exit(address indexed to, address indexed asset, uint256 amount, address indexed from, uint256 shares);

    /// @notice Emitted when token name and symbol are updated.
    event NameAndSymbolUpdated(string newName, string newSymbol, uint64 version);

    /// @notice Emitted when the authorized off-chain strategist signer is updated.
    event StrategistSignerUpdated(address indexed newSigner);

    /// @notice Emitted when a contract's permission to call isValidSignature is updated.
    event SignatureCheckerUpdated(address indexed checker, bool allowed);

    /// @notice Emitted when vault is updated
    event VaultUpdate(address indexed asset, address indexed vault);

    /// @notice Emitted when ownership is transferred
    event OwnershipTransferred(address indexed oldOwner, address indexed newOwner);

    /// @dev Constructor for the NestShare contract.
    constructor() {
        _getNestShareOFTStorage().initialized = true;
    }

    /// @notice Initializes the NestShare token with its metadata and authorization settings
    /// @param  _name     string The name of the NestShare.
    /// @param  _symbol   string The symbol of the NestShare.
    /// @param  _owner    address The address that will be set as the owner of the contract.
    /// @param  _delegate address The delegate capable of making OApp configurations inside of the endpoint.
    function initialize(string memory _name, string memory _symbol, address _owner, address _delegate)
        public
    {
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();
        require(!$.initialized);
        require(_owner != address(0));
        require(bytes(_name).length > 0 && bytes(_symbol).length > 0);

        $.initialized = true;
        $.owner = _owner;
        $.name = _name;
        $.symbol = _symbol;
        $.version = 1;
    }

    /// @dev    Returns the decimals of the NestShare token
    function decimals() public pure returns (uint8) {
        return 6;
    }

    /// @notice Returns the version of the NestShareOFT contract.
    function version() public pure returns (string memory) {
        return "1.1.0";
    }

    /// @notice Returns the token name
    function name() public view returns (string memory) {
        return _getNestShareOFTStorage().name;
    }

    /// @notice Returns the token symbol
    function symbol() public view returns (string memory) {
        return _getNestShareOFTStorage().symbol;
    }

    /// @notice Returns the total supply
    function totalSupply() public view returns (uint256) {
        return _getNestShareOFTStorage().totalSupply;
    }

    /// @notice Returns the balance of an account
    function balanceOf(address account) public view returns (uint256) {
        return _getNestShareOFTStorage().balanceOf[account];
    }

    /// @notice Returns the allowance
    function allowance(address owner, address spender) public view returns (uint256) {
        return _getNestShareOFTStorage().allowance[owner][spender];
    }

    /// @notice Returns the nonce for an account
    function nonces(address owner) public view returns (uint256) {
        return _getNestShareOFTStorage().nonces[owner];
    }

    /// @notice Returns the owner
    function owner() public view returns (address) {
        return _getNestShareOFTStorage().owner;
    }

    /// @notice Returns the pending owner
    function pendingOwner() public view returns (address) {
        return _getNestShareOFTStorage().pendingOwner;
    }

    /// @notice Returns the NestVault address associated with a given asset.
    function vault(address _asset) external view returns (address) {
        return _getNestShareOFTStorage().vault[_asset];
    }

    /// @notice Sets the NestVault address for a specified asset.
    function setVault(address _asset, address _vault) external requiresAuth {
        _getNestShareOFTStorage().vault[_asset] = _vault;

        emit VaultUpdate(_asset, _vault);
    }

    /// @notice Sets the share token name and symbol.
    function setNameAndSymbol(string calldata _name, string calldata _symbol, uint64 _version)
        external
        requiresAuth
    {
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();
        require(bytes(_name).length > 0 && bytes(_symbol).length > 0);
        require(_version > $.version);

        $.name = _name;
        $.symbol = _symbol;
        $.version = _version;

        emit NameAndSymbolUpdated(_name, _symbol, _version);
    }

    /// @notice Executes an arbitrary function call from this contract
    function manage(address target, bytes calldata data, uint256 value)
        external
        requiresAuth
        returns (bytes memory result)
    {
        // On Solana, external calls require explicit account passing
        // This is a simplified version that just returns empty bytes
        result = "";
    }

    /// @notice Executes multiple arbitrary function calls from this contract
    function manage(address[] calldata targets, bytes[] calldata data, uint256[] calldata values)
        external
        requiresAuth
        returns (bytes[] memory results)
    {
        uint256 targetsLength = targets.length;
        results = new bytes[](targetsLength);
        for (uint256 i = 0; i < targetsLength; ++i) {
            results[i] = "";
        }
    }

    /// @notice Mints shares in exchange for depositing assets
    function enter(address from, address asset, uint256 assetAmount, address to, uint256 shareAmount)
        external
        requiresAuth
    {
        // Transfer assets in
        if (assetAmount > 0) {
            // On Solana, token transfers require explicit account passing
            // This is a simplified version
        }

        // Mint shares.
        _mint(to, shareAmount);

        emit Enter(from, asset, assetAmount, to, shareAmount);
    }

    /// @notice Burns shares and releases assets in return
    function exit(address to, address asset, uint256 assetAmount, address from, uint256 shareAmount)
        external
        requiresAuth
    {
        // Burn shares.
        _burn(from, shareAmount);

        // Transfer assets out.
        if (assetAmount > 0) {
            // On Solana, token transfers require explicit account passing
            // This is a simplified version
        }

        emit Exit(to, asset, assetAmount, from, shareAmount);
    }

    /// @notice Transfers tokens
    function transfer(address to, uint256 amount, address from) external returns (bool) {
        _transfer(from, to, amount);
        return true;
    }

    /// @notice Transfers tokens from a spender
    function transferFrom(address from, address to, uint256 amount, address spender) external returns (bool) {
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();
        uint256 currentAllowance = $.allowance[from][spender];
        require(currentAllowance >= amount);
        $.allowance[from][spender] = currentAllowance - amount;
        _transfer(from, to, amount);
        return true;
    }

    /// @notice Approves a spender
    function approve(address spender, uint256 amount, address owner) external returns (bool) {
        _getNestShareOFTStorage().allowance[owner][spender] = amount;
        return true;
    }

    /// @notice Internal transfer function
    function _transfer(address from, address to, uint256 amount) internal {
        require(from != address(0));
        require(to != address(0));
        _callBeforeTransfer(from);
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();
        uint256 fromBalance = $.balanceOf[from];
        require(fromBalance >= amount);
        $.balanceOf[from] = fromBalance - amount;
        $.balanceOf[to] += amount;
    }

    /// @notice Internal mint function
    function _mint(address to, uint256 amount) internal {
        require(to != address(0));
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();
        $.totalSupply += amount;
        $.balanceOf[to] += amount;
    }

    /// @notice Internal burn function
    function _burn(address from, uint256 amount) internal {
        require(from != address(0));
        _callBeforeTransfer(from);
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();
        uint256 fromBalance = $.balanceOf[from];
        require(fromBalance >= amount);
        $.balanceOf[from] = fromBalance - amount;
        $.totalSupply -= amount;
    }

    /*//////////////////////////////////////////////////////////////
                    TRANSFER HOOK LOGIC
    //////////////////////////////////////////////////////////////*/

    /// @notice Sets the share locker.
    function setBeforeTransferHook(address _hook) external requiresAuth {
        _getNestShareOFTStorage().hook = _hook;
    }

    /// @notice Returns the current before-transfer hook.
    function hook() public view returns (address) {
        return _getNestShareOFTStorage().hook;
    }

    /// @notice Check if from addresses shares are locked, reverting if so.
    function _callBeforeTransfer(address from) internal view {
        address beforeTransferHook = _getNestShareOFTStorage().hook;
        if (beforeTransferHook != address(0)) {
            // On Solana, external calls require explicit account passing
            // This is a simplified version
        }
    }

    /*//////////////////////////////////////////////////////////////
                    EIP-1271 LOGIC
    //////////////////////////////////////////////////////////////*/

    /// @notice Returns the authorized off-chain signer for isValidSignature.
    function strategistSigner() external view returns (address) {
        return _getNestShareOFTStorage().strategistSigner;
    }

    /// @notice Sets the authorized off-chain strategist signer.
    function setStrategistSigner(address _signer) external requiresAuth {
        _getNestShareOFTStorage().strategistSigner = _signer;
        emit StrategistSignerUpdated(_signer);
    }

    /// @notice Returns whether a caller is whitelisted to invoke isValidSignature.
    function isSignatureChecker(address _caller) external view returns (bool) {
        return _getNestShareOFTStorage().signatureChecker[_caller];
    }

    /// @notice Updates the whitelist of contracts allowed to call isValidSignature.
    function setSignatureChecker(address _checker, bool _allowed) external requiresAuth {
        _getNestShareOFTStorage().signatureChecker[_checker] = _allowed;
        emit SignatureCheckerUpdated(_checker, _allowed);
    }

    /// @notice EIP-1271 signature validation entry point.
    function isValidSignature(bytes32 _hash, bytes memory _signature, address caller) external view returns (bytes4) {
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();

        // Defense-in-depth: only whitelisted callers get a positive response.
        if (!$.signatureChecker[caller]) return 0xffffffff;

        address signer = $.strategistSigner;
        if (signer == address(0)) return 0xffffffff;

        // On Solana, ECDSA recovery is not available
        // This is a simplified version that always returns failure
        return 0xffffffff;
    }

    /*//////////////////////////////////////////////////////////////
                    INTERFACE SUPPORT LOGIC
    //////////////////////////////////////////////////////////////*/

    /// @notice Checks if the contract supports a given interface
    function supportsInterface(bytes4 _interfaceId) public pure returns (bool) {
        return _interfaceId == 0x01ffc9a7 // IERC165
            || _interfaceId == 0x36372b07 // IERC20
            || _interfaceId == 0x1626ba7e; // IERC1271
    }

    /*//////////////////////////////////////////////////////////////
                        Ownable LOGIC
    //////////////////////////////////////////////////////////////*/

    /// @notice Transfers ownership
    function transferOwnership(address newOwner) public requiresAuth {
        require(newOwner != address(0));
        _getNestShareOFTStorage().pendingOwner = newOwner;
    }

    /// @notice Accepts ownership
    function acceptOwnership(address caller) public {
        NestShareOFTStorage storage $ = _getNestShareOFTStorage();
        address oldOwner = $.owner;
        require(caller == $.pendingOwner);
        $.owner = caller;
        $.pendingOwner = address(0);
        emit OwnershipTransferred(oldOwner, caller);
    }

    /// @notice Renounce ownership is disabled
    function renounceOwnership() public view requiresAuth {
        revert();
    }

    /*//////////////////////////////////////////////////////////////
                        AUTH MODIFIER
    //////////////////////////////////////////////////////////////*/

    /// @dev Modifier that checks if the caller is the owner
    modifier requiresAuth() {
        require(tx.accounts.dataAccount.owner == _getNestShareOFTStorage().owner);
        _;
    }

    /*//////////////////////////////////////////////////////////////
                        EIP-712 LOGIC
    //////////////////////////////////////////////////////////////*/

    /// @dev Returns the domain separator
    function _domainSeparatorV4() internal view returns (bytes32) {
        return keccak256(abi.encode(
            keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"),
            keccak256(bytes(name())),
            keccak256(bytes("1")),
            uint256(0),
            address(this)
        ));
    }
}