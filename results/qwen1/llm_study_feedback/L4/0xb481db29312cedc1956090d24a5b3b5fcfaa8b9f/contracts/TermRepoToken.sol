//SPDX-License-Identifier: CC-BY-NC-ND-4.0
pragma solidity ^0.8.22;

@program_id("TermRepoToken111111111111111111111111111111")
contract TermRepoToken {
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant DEVOPS_ROLE = keccak256("DEVOPS_ROLE");
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
    bytes32 public constant BURNER_ROLE = keccak256("BURNER_ROLE");
    bytes32 public constant INITIALIZER_ROLE = keccak256("INITIALIZER_ROLE");

    uint8 internal decimalPlaces;
    bool internal termContractPaired;
    bool public mintingPaused;
    bool public burningPaused;
    uint256 public redemptionValue;
    bytes32 public termRepoId;
    uint256 public mintExposureCap;

    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    uint256 private _totalSupply;
    string private _name;
    string private _symbol;
    mapping(bytes32 => mapping(address => bool)) private _roles;

    address public purchaseToken;
    address public termRepoCollateralManager;
    address public termRepoServicer;
    address internal emitter;

    uint256 internal constant expScale = 1e18;

    modifier onlyRole(bytes32 role, address sender) {
        require(_roles[role][sender]);
        _;
    }

    modifier whileMintingNotPaused() {
        require(!mintingPaused);
        _;
    }

    modifier whileBurningNotPaused() {
        require(!burningPaused);
        _;
    }

    modifier notTermContractPaired() {
        require(!termContractPaired);
        termContractPaired = true;
        _;
    }

    constructor() {}

    function initialize(
        string calldata termRepoId_,
        string calldata name_,
        string calldata symbol_,
        uint8 decimalPlaces_,
        uint256 redemptionValue_,
        uint256 mintExposureCap_,
        address termInitializer_,
        address purchaseToken_,
        address termRepoCollateralManager_,
        address termRepoServicer_
    ) external {
        _name = name_;
        _symbol = symbol_;
        _grantRole(INITIALIZER_ROLE, termInitializer_);

        decimalPlaces = decimalPlaces_;
        redemptionValue = redemptionValue_;
        require(
            purchaseToken_ != address(0) &&
                termRepoCollateralManager_ != address(0) &&
                termRepoServicer_ != address(0)
        );
        purchaseToken = purchaseToken_;
        termRepoCollateralManager = termRepoCollateralManager_;
        termRepoServicer = termRepoServicer_;

        termRepoId = keccak256(abi.encodePacked(termRepoId_));
        mintExposureCap = mintExposureCap_;
        mintingPaused = false;
        termContractPaired = false;
    }

    function pairTermContracts(
        address termRepoServicer_,
        address emitter_,
        address devopsMultisig_,
        address adminWallet_,
        address sender
    ) external onlyRole(INITIALIZER_ROLE, sender) notTermContractPaired {
        emitter = emitter_;

        _grantRole(ADMIN_ROLE, adminWallet_);
        _grantRole(MINTER_ROLE, termRepoServicer_);
        _grantRole(BURNER_ROLE, termRepoServicer_);
        _grantRole(DEVOPS_ROLE, devopsMultisig_);
    }

    function resetMintExposureCap(
        uint256 mintExposureCap_,
        address sender
    ) external onlyRole(ADMIN_ROLE, sender) {
        mintExposureCap = mintExposureCap_;
    }

    function totalRedemptionValue() external view returns (uint256) {
        uint256 totalValue = (_totalSupply * redemptionValue) / expScale;
        return totalValue;
    }

    function burn(
        address account,
        uint256 amount,
        address sender
    ) external onlyRole(BURNER_ROLE, sender) whileBurningNotPaused {
        _burn(account, amount);
        mintExposureCap += amount;
    }

    function burnAndReturnValue(
        address account,
        uint256 amount,
        address sender
    )
        external
        onlyRole(BURNER_ROLE, sender)
        whileBurningNotPaused
        returns (uint256)
    {
        _burn(account, amount);
        mintExposureCap += amount;
        uint256 valueBurned = (amount * redemptionValue) / expScale;
        return valueBurned;
    }

    function mintRedemptionValue(
        address account,
        uint256 redemptionAmount,
        address sender
    )
        external
        whileMintingNotPaused
        onlyRole(MINTER_ROLE, sender)
        returns (uint256)
    {
        uint256 numTokens = (redemptionAmount * expScale) / redemptionValue;
        _mint(account, numTokens);
        return numTokens;
    }

    function mintTokens(
        address account,
        uint256 numTokens,
        address sender
    )
        external
        whileMintingNotPaused
        onlyRole(MINTER_ROLE, sender)
        returns (uint256)
    {
        _mint(account, numTokens);
        uint256 redemptionValueMinted = (numTokens * redemptionValue) / expScale;
        return redemptionValueMinted;
    }

    function decrementMintExposureCap(
        uint256 supplyMinted,
        address sender
    ) external onlyRole(MINTER_ROLE, sender) {
        require(supplyMinted <= mintExposureCap);
        mintExposureCap -= supplyMinted;
    }

    function decimals() public view virtual returns (uint8) {
        return decimalPlaces;
    }

    function getCollateralRequirements()
        external
        view
        returns (
            address[] memory collateralTokens,
            uint256[] memory maintenanceRatios
        )
    {
        collateralTokens = new address[](0);
        maintenanceRatios = new uint256[](0);
    }

    function pauseMinting(address sender) external onlyRole(ADMIN_ROLE, sender) {
        mintingPaused = true;
    }

    function unpauseMinting(address sender) external onlyRole(ADMIN_ROLE, sender) {
        mintingPaused = false;
    }

    function pauseBurning(address sender) external onlyRole(ADMIN_ROLE, sender) {
        burningPaused = true;
    }

    function unpauseBurning(address sender) external onlyRole(ADMIN_ROLE, sender) {
        burningPaused = false;
    }

    function _authorizeUpgrade(
        address impl,
        address sender
    ) internal onlyRole(DEVOPS_ROLE, sender) {
    }

    function _grantRole(bytes32 role, address account) internal {
        _roles[role][account] = true;
    }

    function totalSupply() public view returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) public view returns (uint256) {
        return _balances[account];
    }

    function name() public view returns (string memory) {
        return _name;
    }

    function symbol() public view returns (string memory) {
        return _symbol;
    }

    function _mint(address account, uint256 amount) internal {
        require(account != address(0));
        _totalSupply += amount;
        _balances[account] += amount;
    }

    function _burn(address account, uint256 amount) internal {
        require(account != address(0));
        require(_balances[account] >= amount);
        _balances[account] -= amount;
        _totalSupply -= amount;
    }

    function transfer(address to, uint256 amount, address sender) public returns (bool) {
        require(to != address(0));
        require(_balances[sender] >= amount);
        _balances[sender] -= amount;
        _balances[to] += amount;
        return true;
    }

    function approve(address spender, uint256 amount, address sender) public returns (bool) {
        _allowances[sender][spender] = amount;
        return true;
    }

    function allowance(address owner, address spender) public view returns (uint256) {
        return _allowances[owner][spender];
    }

    function transferFrom(address from, address to, uint256 amount, address sender) public returns (bool) {
        require(from != address(0));
        require(to != address(0));
        require(_balances[from] >= amount);
        require(_allowances[from][sender] >= amount);
        _balances[from] -= amount;
        _balances[to] += amount;
        _allowances[from][sender] -= amount;
        return true;
    }
}