contract AaveV3GatewayFactory {
    bytes32 public constant DEPLOYER_ROLE = keccak256("DEPLOYER_ROLE");
    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;

    address public BEACON;
    mapping(address => address) public gatewayOf;

    mapping(bytes32 => mapping(address => bool)) private _roles;

    event GatewayDeployed(address asset, address gateway, address aToken, address pool);
    event RoleGranted(bytes32 indexed role, address indexed account, address indexed sender);

    modifier onlyRole(bytes32 role) {
        require(_roles[role][tx.accounts.dataAccount.key], "unauthorized");
        _;
    }

    constructor(
        @mutableSigner address admin,
        @mutableSigner address initialDeployer,
        @mutableSigner address beaconOwner,
        @mutableSigner address implementation
    ) {
        require(implementation != address(0));
        require(beaconOwner != address(0));
        require(admin != address(0));
        address deployer = initialDeployer;
        if (deployer == address(0)) deployer = admin;
        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _grantRole(DEPLOYER_ROLE, deployer);
        BEACON = implementation;
    }

    function _grantRole(bytes32 role, address account) internal {
        _roles[role][account] = true;
        emit RoleGranted(role, account, tx.accounts.dataAccount.key);
    }

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return _roles[role][account];
    }

    function deployGateway(
        @mutableSigner address caller,
        @mutable address asset,
        @mutable address pool,
        @mutable address aToken,
        @mutable address gatewayAdmin,
        string memory name,
        string memory symbol,
        uint16 referralCode,
        uint64 deadShares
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
        require(deadShares > 0);

        address gateway = address(0);
        gatewayOf[asset] = gateway;
        emit GatewayDeployed(asset, gateway, aToken, pool);

        return gateway;
    }
}