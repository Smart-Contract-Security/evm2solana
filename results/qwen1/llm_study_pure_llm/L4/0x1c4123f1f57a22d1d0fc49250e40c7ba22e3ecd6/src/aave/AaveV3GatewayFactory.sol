// SPDX-License-Identifier: Unlicense
// All Rights Reserved © Yield
pragma solidity ^0.8.0;

interface IPool {}

contract AaveV3Gateway {
    function initialize(address asset, string memory name, string memory symbol, address pool, address aToken, address gatewayAdmin, uint16 referralCode) external {}
    function deposit(uint256 amount, address receiver) external returns (uint256) { return 0; }
}

interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

library SafeERC20 {
    function safeTransferFrom(IERC20 token, address from, address to, uint256 value) internal {
        require(token.transferFrom(from, to, value), "SafeERC20: transferFrom failed");
    }
    function forceApprove(IERC20 token, address spender, uint256 value) internal {
        token.approve(spender, 0);
        require(token.approve(spender, value), "SafeERC20: approve failed");
    }
}

abstract contract Context {
    function _msgSender() internal view virtual returns (address) {
        return msg.sender;
    }
}

abstract contract AccessControl is Context {
    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;

    mapping(bytes32 => mapping(address => bool)) private _roles;

    modifier onlyRole(bytes32 role) {
        require(hasRole(role, _msgSender()), "AccessControl: unauthorized");
        _;
    }

    function hasRole(bytes32 role, address account) public view virtual returns (bool) {
        return _roles[role][account];
    }

    function _grantRole(bytes32 role, address account) internal virtual {
        _roles[role][account] = true;
    }
}

contract UpgradeableBeacon {
    address public implementation;
    address public owner;

    constructor(address implementation_, address owner_) {
        implementation = implementation_;
        owner = owner_;
    }
}

contract BeaconProxy {
    address public beacon;
    constructor(address beacon_, bytes memory data) {
        beacon = beacon_;
    }
}

/// @title AaveV3GatewayFactory
/// @notice Deploys one AaveV3Gateway per underlying asset using the beacon proxy pattern.
contract AaveV3GatewayFactory is AccessControl {
    using SafeERC20 for IERC20;

    /// @notice Thrown when a required address parameter is the zero address.
    error ZeroAddress();

    /// @notice Thrown when attempting to deploy a gateway for an asset that already has one.
    error AlreadyDeployed();

    /// @notice Thrown when deadShares is zero.
    error ZeroDeadShares();

    /// @notice Emitted when a new gateway is deployed for an asset.
    event GatewayDeployed(address indexed asset, address indexed gateway, address indexed aToken, address pool);

    /// @notice Role that is allowed to deploy new gateways.
    bytes32 public constant DEPLOYER_ROLE = keccak256("DEPLOYER_ROLE");

    /// @notice The upgradeable beacon shared by all deployed gateway proxies.
    UpgradeableBeacon public BEACON;

    /// @notice Maps an underlying asset to its deployed gateway proxy address.
    mapping(address => address) public gatewayOf;

    /// @notice Constructs the factory and deploys the beacon.
    constructor(address implementation, address beaconOwner, address admin, address initialDeployer) {
        if (implementation == address(0)) revert ZeroAddress();
        if (beaconOwner == address(0)) revert ZeroAddress();
        if (admin == address(0)) revert ZeroAddress();
        address deployer = initialDeployer;
        if (deployer == address(0)) deployer = admin;
        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _grantRole(DEPLOYER_ROLE, deployer);

        BEACON = new UpgradeableBeacon(implementation, beaconOwner);
    }

    /// @notice Deploys a new beacon proxy gateway for `asset` and initializes it.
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
            bytes memory initData = abi.encodeWithSelector(
                AaveV3Gateway.initialize.selector,
                asset, name, symbol, pool, aToken, gatewayAdmin, referralCode
            );
            gateway = address(new BeaconProxy(address(BEACON), initData));
        }

        gatewayOf[assetAddr] = gateway;
        emit GatewayDeployed(assetAddr, gateway, address(aToken), address(pool));

        asset.safeTransferFrom(msg.sender, address(this), deadShares);
        asset.forceApprove(gateway, deadShares);
        AaveV3Gateway(gateway).deposit(deadShares, address(0xdead));

        return gateway;
    }
}