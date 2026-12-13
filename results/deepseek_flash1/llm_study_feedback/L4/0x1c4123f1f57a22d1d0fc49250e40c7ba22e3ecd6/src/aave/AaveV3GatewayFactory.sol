// SPDX-License-Identifier: Unlicense
// All Rights Reserved © Yield
pragma solidity ^0.8.30;

import { AaveV3Gateway } from "src/aave/AaveV3Gateway.sol";
import { IPool } from "src/aave/interfaces/IPool.sol";

import { IERC20 } from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import { SafeERC20 } from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

/// @title AaveV3GatewayFactory
/// @notice Deploys one {@link AaveV3Gateway} per underlying asset using the beacon proxy pattern.
/// @dev
/// - Uses {UpgradeableBeacon} so all deployed {BeaconProxy} instances share an implementation.
/// - Enforces a single gateway per `asset` via {gatewayOf}.
/// - Role-gated deployment via {DEPLOYER_ROLE}.
contract AaveV3GatewayFactory {
    using SafeERC20 for IERC20;

    /// @notice Thrown when a required address parameter is the zero address.
    error ZeroAddress();

    /// @notice Thrown when attempting to deploy a gateway for an asset that already has one.
    error AlreadyDeployed();

    /// @notice Thrown when deadShares is zero.
    error ZeroDeadShares();

    /// @notice Emitted when a new gateway is deployed for an asset.
    /// @param asset The underlying ERC20 asset the gateway wraps.
    /// @param gateway The deployed beacon proxy address (the gateway).
    /// @param aToken The Aave aToken corresponding to `asset` in `pool`.
    /// @param pool The Aave Pool used by the gateway.
    event GatewayDeployed(address indexed asset, address indexed gateway, address indexed aToken, address pool);

    /// @notice Role that is allowed to deploy new gateways.
    bytes32 public constant DEPLOYER_ROLE = keccak256("DEPLOYER_ROLE");

    /// @notice The upgradeable beacon shared by all deployed gateway proxies.
    /// @dev Immutable after construction.
    address public immutable BEACON;

    /// @notice Maps an underlying asset to its deployed gateway proxy address.
    /// @dev If `gatewayOf[asset] == address(0)`, no gateway has been deployed for that asset yet.
    mapping(address asset => address gateway) public gatewayOf;

    /// @notice Constructs the factory and deploys the beacon.
    /// @dev
    /// Grants:
    /// - {DEFAULT_ADMIN_ROLE} to `admin`
    /// - {DEPLOYER_ROLE} to `initialDeployer` if nonzero, otherwise to `admin`
    /// Then deploys the beacon owned by `beaconOwner`.
    /// @param implementation The initial implementation used by the beacon (AaveV3Gateway logic contract).
    /// @param beaconOwner The owner of the beacon (controls implementation upgrades).
    /// @param admin The AccessControl admin for this factory.
    /// @param initialDeployer Optional deployer; if zero, defaults to `admin`.
    constructor(address implementation, address beaconOwner, address admin, address initialDeployer) {
        if (implementation == address(0)) revert ZeroAddress();
        if (beaconOwner == address(0)) revert ZeroAddress();
        if (admin == address(0)) revert ZeroAddress();
        address deployer = initialDeployer;
        if (deployer == address(0)) deployer = admin;
        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _grantRole(DEPLOYER_ROLE, deployer);

        BEACON = address(new UpgradeableBeacon(implementation, beaconOwner));
    }

    /// @notice Deploys a new beacon proxy gateway for `asset` and initializes it.
    /// @dev
    /// Requirements:
    /// - Caller must have {DEPLOYER_ROLE}.
    /// - `asset`, `pool`, `aToken`, and `gatewayAdmin` must be nonzero addresses.
    /// - A gateway must not already exist for `asset` (see {gatewayOf}).
    /// - `deadShares` must be nonzero.
    ///
    /// Initialization:
    /// Calls {AaveV3Gateway.initialize} on the newly deployed proxy using `abi.encodeCall`.
    /// After deployment, pulls `deadShares` of `asset` from the caller, approves the gateway,
    /// and calls {AaveV3Gateway.deposit} minting shares to `address(0)` to prevent inflation attacks.
    ///
    /// Emits {GatewayDeployed} on success.
    /// @param asset The underlying ERC20 asset to be managed by the gateway.
    /// @param name The ERC20 name for the gateway shares
    /// @param symbol The ERC20 symbol for the gateway shares token.
    /// @param pool The Aave Pool used for deposit/withdraw interactions.
    /// @param aToken The corresponding aToken for `asset` in `pool`.
    /// @param gatewayAdmin The admin/owner role address used by the deployed gateway (passed into initialize).
    /// @param referralCode The referral code forwarded to the gateway for deposits (if used by the gateway).
    /// @param deadShares Amount of assets to deposit as dead shares (minted to address(0)).
    /// @return gateway The deployed gateway proxy address.
    function deployGateway(
        IERC20 asset,
        string memory name,
        string memory symbol,
        IPool pool,
        IERC20 aToken,
        address gatewayAdmin,
        uint16 referralCode,
        uint256 deadShares
    )
        external
        onlyRole(DEPLOYER_ROLE)
        returns (address)
    {
        address assetAddr = address(asset);
        if (assetAddr == address(0)) revert ZeroAddress();
        if (address(pool) == address(0)) revert ZeroAddress();
        if (address(aToken) == address(0)) revert ZeroAddress();
        if (gatewayAdmin == address(0)) revert ZeroAddress();
        if (gatewayOf[assetAddr] != address(0)) revert AlreadyDeployed();
        if (deadShares == 0) revert ZeroDeadShares();

        address gateway;
        {
            bytes memory initData = abi.encodeCall(
                AaveV3Gateway.initialize, (asset, name, symbol, pool, aToken, gatewayAdmin, referralCode)
            );
            gateway = address(new BeaconProxy(BEACON, initData));
        }

        gatewayOf[assetAddr] = gateway;
        emit GatewayDeployed(assetAddr, gateway, address(aToken), address(pool));

        asset.safeTransferFrom(msg.sender, address(this), deadShares);
        asset.forceApprove(gateway, deadShares);
        AaveV3Gateway(gateway).deposit(deadShares, address(0xdead));

        return gateway;
    }

    // AccessControl implementation (simplified for Solana)
    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;
    mapping(bytes32 => mapping(address => bool)) private _roles;
    mapping(bytes32 => mapping(address => bool)) private _roleAdmins;

    modifier onlyRole(bytes32 role) {
        require(_roles[role][msg.sender], "AccessControl: sender missing role");
        _;
    }

    function _grantRole(bytes32 role, address account) internal {
        _roles[role][account] = true;
    }

    function _revokeRole(bytes32 role, address account) internal {
        _roles[role][account] = false;
    }

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return _roles[role][account];
    }

    function grantRole(bytes32 role, address account) external onlyRole(getRoleAdmin(role)) {
        _grantRole(role, account);
    }

    function revokeRole(bytes32 role, address account) external onlyRole(getRoleAdmin(role)) {
        _revokeRole(role, account);
    }

    function renounceRole(bytes32 role, address account) external {
        require(account == msg.sender, "AccessControl: can only renounce for self");
        _revokeRole(role, account);
    }

    function getRoleAdmin(bytes32 role) public view returns (bytes32) {
        return _roleAdmins[role][msg.sender] ? role : DEFAULT_ADMIN_ROLE;
    }

    function _setRoleAdmin(bytes32 role, bytes32 adminRole) internal {
        _roleAdmins[role][msg.sender] = true;
    }
}

// Minimal UpgradeableBeacon implementation for Solana
contract UpgradeableBeacon {
    address public immutable implementation;
    address public owner;

    event Upgraded(address indexed implementation);

    constructor(address implementation_, address owner_) {
        require(implementation_ != address(0), "Zero implementation");
        require(owner_ != address(0), "Zero owner");
        implementation = implementation_;
        owner = owner_;
    }

    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    function upgradeTo(address newImplementation) external onlyOwner {
        require(newImplementation != address(0), "Zero implementation");
        emit Upgraded(newImplementation);
    }
}

// Minimal BeaconProxy implementation for Solana
contract BeaconProxy {
    address public immutable beacon;

    constructor(address beacon_, bytes memory data) {
        require(beacon_ != address(0), "Zero beacon");
        beacon = beacon_;
        (bool success, ) = beacon_.delegatecall(data);
        require(success, "Init failed");
    }

    fallback() external {
        address impl = UpgradeableBeacon(beacon).implementation();
        assembly {
            calldatacopy(0, 0, calldatasize())
            let result := delegatecall(gas(), impl, 0, calldatasize(), 0, 0)
            returndatacopy(0, 0, returndatasize())
            switch result
            case 0 { revert(0, returndatasize()) }
            default { return(0, returndatasize()) }
        }
    }
}