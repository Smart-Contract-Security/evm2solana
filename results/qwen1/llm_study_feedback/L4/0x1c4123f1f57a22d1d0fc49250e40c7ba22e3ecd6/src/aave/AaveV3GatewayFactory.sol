// SPDX-License-Identifier: Unlicense
// All Rights Reserved © Yield
pragma solidity ^0.8.0;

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
        require(token.transferFrom(from, to, value));
    }
    function forceApprove(IERC20 token, address spender, uint256 value) internal {
        require(token.approve(spender, value));
    }
}

struct UpgradeableBeaconData {
    address implementation;
    address owner;
}

abstract contract AccessControl {
    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;
    mapping(bytes32 => mapping(address => bool)) private _roles;

    modifier onlyRole(bytes32 role) {
        require(_roles[role][tx.accounts[0].key]);
        _;
    }

    function _grantRole(bytes32 role, address account) internal {
        _roles[role][account] = true;
    }

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return _roles[role][account];
    }
}

@program_id("FactXXXXXXXXXXXXXXXXXXXXXXXXXXXX")
contract AaveV3GatewayFactory is AccessControl {
    event GatewayDeployed(address indexed asset, address indexed gateway, address indexed aToken, address pool);

    bytes32 public constant DEPLOYER_ROLE = keccak256("DEPLOYER_ROLE");

    UpgradeableBeaconData public beaconData;

    mapping(address => address) public gatewayOf;

    constructor(address implementation, address beaconOwner, address admin, address initialDeployer) {
        require(implementation != address(0));
        require(beaconOwner != address(0));
        require(admin != address(0));
        address deployer = initialDeployer;
        if (deployer == address(0)) deployer = admin;
        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _grantRole(DEPLOYER_ROLE, deployer);

        beaconData = UpgradeableBeaconData(implementation, beaconOwner);
    }

    function deployGateway(
        address asset,
        string memory name,
        string memory symbol,
        address pool,
        address aToken,
        address gatewayAdmin,
        uint16 referralCode,
        uint256 deadShares
    )
        external
        onlyRole(DEPLOYER_ROLE)
        returns (address)
    {
        require(asset != address(0));
        require(pool != address(0));
        require(aToken != address(0));
        require(gatewayAdmin != address(0));
        require(gatewayOf[asset] == address(0));
        require(deadShares != 0);

        // On Solana, program deployment is handled externally.
        // We record the intended gateway address derived from the asset.
        address gateway = address(uint160(uint256(keccak256(abi.encodePacked(asset)))));

        gatewayOf[asset] = gateway;
        emit GatewayDeployed(asset, gateway, aToken, pool);

        SafeERC20.safeTransferFrom(IERC20(asset), tx.accounts[0].key, address(this), deadShares);
        SafeERC20.forceApprove(IERC20(asset), gateway, deadShares);

        return gateway;
    }
}