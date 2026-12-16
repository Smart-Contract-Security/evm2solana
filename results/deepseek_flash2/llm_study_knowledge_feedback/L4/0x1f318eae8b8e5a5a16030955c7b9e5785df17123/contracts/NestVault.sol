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
    
    /// @notice The address of the accountant contract
    address private _accountant;
    
    /// @notice The address of the underlying asset
    address private _asset;
    
    /// @notice The address of the owner
    address private _owner;
    
    /// @notice The minimum rate allowed for the vault
    uint256 private _minRate;
    
    /// @notice The operator registry address
    address private _operatorRegistry;
    
    /// @notice Flag to track if the contract has been initialized
    bool private _initialized;

    /// @notice Initializes the contract with the address of the share and base tokens.
    /// @param _share The address of the share token
    /// @param _permit2 The address of the permit2 contract
    constructor(address _share, address _permit2) {
        _share = _share;
        _permit2 = _permit2;
    }

    /// @notice Initializes the vault with the necessary configurations
    /// @dev    Initializes key components such as the accountant, asset, and owner
    /// @param  _accountant                     address The address of the NestHubAccountant contract
    /// @param  _asset                          address The underlying asset that users deposit (e.g., ERC20 token)
    /// @param  _owner                          address The address of the owner of the vault
    /// @param  _minRate                        uint256 The minimum rate allowed for the vault,
    ///                                                 it should be less than the decimals of the underlying asset
    /// @param  _operatorRegistry               address The operator registry (zero disables registry)
    function initialize(
        address _accountant,
        address _asset,
        address _owner,
        uint256 _minRate,
        address _operatorRegistry
    ) external virtual {
        require(!_initialized, "Already initialized");
        _initialized = true;
        _accountant = _accountant;
        _asset = _asset;
        _owner = _owner;
        _minRate = _minRate;
        _operatorRegistry = _operatorRegistry;
    }

    /// @notice Returns the version of the NestVault contract.
    /// @dev    This version is used to track contract upgrades.
    /// @return string A string representing the version of the contract.
    function version() public pure returns (string memory) {
        return "1.1.0";
    }

    /// @notice Deposits assets into the vault and mints shares to the receiver
    /// @param _assets The amount of assets to deposit
    /// @param _receiver The address to receive the shares
    /// @return The amount of shares minted
    function deposit(uint256 _assets, address _receiver) public virtual returns (uint256) {
        // Simplified deposit logic - in a real implementation this would interact with the asset token
        require(_assets > 0, "Amount must be greater than 0");
        require(_receiver != address(0), "Invalid receiver");
        
        // Return the amount of shares minted (1:1 for simplicity)
        return _assets;
    }

    /// @notice Mints shares to the receiver by depositing assets
    /// @param _shares The amount of shares to mint
    /// @param _receiver The address to receive the shares
    /// @return The amount of assets deposited
    function mint(uint256 _shares, address _receiver) public virtual returns (uint256) {
        // Simplified mint logic - in a real implementation this would interact with the asset token
        require(_shares > 0, "Amount must be greater than 0");
        require(_receiver != address(0), "Invalid receiver");
        
        // Return the amount of assets deposited (1:1 for simplicity)
        return _shares;
    }
}