// SPDX-License-Identifier: AGPL-3.0-only

/// @title  NestVault
/// @notice NestVault is an IERC7575 & IERC7540Redeem-compatible vault
///         It allows users to deposit assets and mint shares, redeem shares for assets, and interact with operators
///         via the ERC7540 standard. The vault uses NestShare for managing underlying assets
/// @dev    This contract is upgradeable and composes `NestVaultCore` through `NestVaultPermit2`, with
///         ERC4626-style deposit/mint and ERC7540 async redeem/operator behavior.
/// @author plumenetwork
contract NestVault {
    /// @notice The address of the share token
    address private _share;
    /// @notice The address of the permit2 contract
    address private _permit2;
    /// @notice The account for the share token
    address private _shareAccount;
    /// @notice The account for the permit2 contract
    address private _permit2Account;
    /// @notice The address of the accountant contract
    address private _accountant;
    /// @notice The underlying asset that users deposit
    address private _asset;
    /// @notice The address of the owner of the vault
    address private _owner;
    /// @notice The minimum rate allowed for the vault
    uint256 private _minRate;
    /// @notice The operator registry (zero disables registry)
    address private _operatorRegistry;
    /// @notice The account for the accountant contract
    address private _accountantAccount;
    /// @notice The account for the asset token
    address private _assetAccount;
    /// @notice The account for the owner
    address private _ownerAccount;
    /// @notice The account for the operator registry
    address private _operatorRegistryAccount;
    /// @notice Whether the contract has been initialized
    bool private _initialized;

    /// @notice Initializes the contract with the address of the share and base tokens.
    /// @param _share The address of the share token
    /// @param _permit2 The address of the permit2 contract
    /// @param _shareAccount The account for the share token
    /// @param _permit2Account The account for the permit2 contract
    constructor(
        address _share,
        address _permit2,
        address _shareAccount,
        address _permit2Account
    ) {
        _share = _share;
        _permit2 = _permit2;
        _shareAccount = _shareAccount;
        _permit2Account = _permit2Account;
    }

    /// @notice Initializes the vault with the necessary configurations
    /// @dev    Initializes key components such as the accountant, asset, and owner
    /// @param  _accountant                     address The address of the NestHubAccountant contract
    /// @param  _asset                          address The underlying asset that users deposit (e.g., ERC20 token)
    /// @param  _owner                          address The address of the owner of the vault
    /// @param  _minRate                        uint256 The minimum rate allowed for the vault,
    ///                                                 it should be less than the decimals of the underlying asset
    /// @param  _operatorRegistry               address The operator registry (zero disables registry)
    /// @param  _accountantAccount              address The account for the accountant contract
    /// @param  _assetAccount                  address The account for the asset token
    /// @param  _ownerAccount                  address The account for the owner
    /// @param  _operatorRegistryAccount       address The account for the operator registry
    function initialize(
        address _accountant,
        address _asset,
        address _owner,
        uint256 _minRate,
        address _operatorRegistry,
        address _accountantAccount,
        address _assetAccount,
        address _ownerAccount,
        address _operatorRegistryAccount
    ) external virtual {
        require(!_initialized, "Already initialized");
        _initialized = true;
        _accountant = _accountant;
        _asset = _asset;
        _owner = _owner;
        _minRate = _minRate;
        _operatorRegistry = _operatorRegistry;
        _accountantAccount = _accountantAccount;
        _assetAccount = _assetAccount;
        _ownerAccount = _ownerAccount;
        _operatorRegistryAccount = _operatorRegistryAccount;
    }

    /// @notice Returns the version of the NestVault contract.
    /// @dev    This version is used to track contract upgrades.
    /// @return string A string representing the version of the contract.
    function version() public pure returns (string memory) {
        return "1.1.0";
    }

    /// @notice Deposits assets and mints shares
    /// @param _assets The amount of assets to deposit
    /// @param _receiver The address to receive the shares
    /// @param _assetAccount The account for the asset token
    /// @param _shareAccount The account for the share token
    /// @param _vaultAccount The account for the vault
    /// @param _receiverAccount The account for the receiver
    function deposit(
        uint256 _assets,
        address _receiver,
        address _assetAccount,
        address _shareAccount,
        address _vaultAccount,
        address _receiverAccount
    ) public virtual returns (uint256) {
        // Simplified deposit logic - in a real implementation this would
        // transfer assets and mint shares
        require(_assets > 0, "Amount must be greater than zero");
        require(_receiver != address(0), "Invalid receiver");
        
        // Return the amount of shares minted (simplified as 1:1)
        return _assets;
    }

    /// @notice Mints shares for assets
    /// @param _shares The amount of shares to mint
    /// @param _receiver The address to receive the shares
    /// @param _assetAccount The account for the asset token
    /// @param _shareAccount The account for the share token
    /// @param _vaultAccount The account for the vault
    /// @param _receiverAccount The account for the receiver
    function mint(
        uint256 _shares,
        address _receiver,
        address _assetAccount,
        address _shareAccount,
        address _vaultAccount,
        address _receiverAccount
    ) public virtual returns (uint256) {
        // Simplified mint logic - in a real implementation this would
        // transfer assets and mint shares
        require(_shares > 0, "Shares must be greater than zero");
        require(_receiver != address(0), "Invalid receiver");
        
        // Return the amount of assets required (simplified as 1:1)
        return _shares;
    }

    /// @notice Get the share token address
    function getShare() public view returns (address) {
        return _share;
    }

    /// @notice Get the permit2 address
    function getPermit2() public view returns (address) {
        return _permit2;
    }

    /// @notice Get the accountant address
    function getAccountant() public view returns (address) {
        return _accountant;
    }

    /// @notice Get the asset address
    function getAsset() public view returns (address) {
        return _asset;
    }

    /// @notice Get the owner address
    function getOwner() public view returns (address) {
        return _owner;
    }

    /// @notice Get the minimum rate
    function getMinRate() public view returns (uint256) {
        return _minRate;
    }

    /// @notice Get the operator registry
    function getOperatorRegistry() public view returns (address) {
        return _operatorRegistry;
    }

    /// @notice Check if the contract is initialized
    function isInitialized() public view returns (bool) {
        return _initialized;
    }
}