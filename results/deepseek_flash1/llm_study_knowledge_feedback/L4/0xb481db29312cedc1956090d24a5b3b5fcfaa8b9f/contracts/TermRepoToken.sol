//SPDX-License-Identifier: CC-BY-NC-ND-4.0
pragma solidity ^0.8.22;

import {ExponentialNoError} from "./lib/ExponentialNoError.sol";
import {TermRepoTokenConfig} from "./lib/TermRepoTokenConfig.sol";
import {TermContractsPausable} from "./lib/TermContractsPausable.sol";
import {ITermRepoCollateralManager} from "./interfaces/ITermRepoCollateralManager.sol";
import {ITermRepoToken} from "./interfaces/ITermRepoToken.sol";
import {ITermRepoServicer} from "./interfaces/ITermRepoServicer.sol";
import {ITermRepoTokenErrors} from "./interfaces/ITermRepoTokenErrors.sol";
import {ITermEventEmitter} from "./interfaces/ITermEventEmitter.sol";
import {Versionable} from "./lib/Versionable.sol";

/// @author TermLabs
/// @title Term Repo Token
/// @notice This is an ERC-20 contract to track claims to the aggregate repurchase obligations due on the repurchase date across all borrowers to a Term Repo
/// @dev This contract belongs to the Term Servicer group of contracts and is specific to a Term Repo deployment
contract TermRepoToken is
    ExponentialNoError,
    ITermRepoTokenErrors,
    ITermRepoToken,
    TermContractsPausable,
    Versionable
{
    // ========================================================================
    // = Access Roles  ========================================================
    // ========================================================================

    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant DEVOPS_ROLE = keccak256("DEVOPS_ROLE");
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
    bytes32 public constant BURNER_ROLE = keccak256("BURNER_ROLE");
    bytes32 public constant INITIALIZER_ROLE = keccak256("INITIALIZER_ROLE");

    // ========================================================================
    // = State Variables ======================================================
    // ========================================================================
    uint8 internal decimalPlaces; // NOTE: aligned with purchase token
    bool internal termContractPaired;
    bool public mintingPaused;
    bool public burningPaused;
    uint256 public redemptionValue; // NOTE: number of purchase tokens per unit
    bytes32 public termRepoId;
    uint256 public mintExposureCap;
    TermRepoTokenConfig public config;
    address internal emitter;

    // Token state
    string internal tokenName;
    string internal tokenSymbol;
    uint256 internal totalTokenSupply;
    mapping(address => uint256) internal balances;
    mapping(address => mapping(address => uint256)) internal allowances;

    // Access control
    mapping(bytes32 => mapping(address => bool)) internal roleMembers;
    mapping(bytes32 => bool) internal roleExists;

    // Initialization
    bool internal initialized;
    bool internal initializersDisabled;

    // ========================================================================
    // = Modifiers  ===========================================================
    // ========================================================================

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

    modifier onlyRole(bytes32 role) {
        require(hasRole(role, tx.accounts.dataAccount.key));
        _;
    }

    modifier initializer() {
        require(!initialized);
        initialized = true;
        _;
    }

    // ========================================================================
    // = Deploy (https://docs.openzeppelin.com/contracts/4.x/upgradeable) =====
    // ========================================================================

    constructor() {
        initializersDisabled = true;
    }

    function initialize(
        string calldata termRepoId_,
        string calldata name_,
        string calldata symbol_,
        uint8 decimalPlaces_,
        uint256 redemptionValue_,
        uint256 mintExposureCap_,
        address termInitializer_,
        TermRepoTokenConfig calldata config_
    ) external initializer {
        require(!initializersDisabled);
        
        tokenName = name_;
        tokenSymbol = symbol_;

        _grantRole(INITIALIZER_ROLE, termInitializer_);

        // slither-disable-start reentrancy-no-eth events-maths
        decimalPlaces = decimalPlaces_;
        redemptionValue = redemptionValue_;
        require(
            config_.purchaseToken != address(0) &&
                config_.termRepoCollateralManager != address(0) &&
                config_.termRepoServicer != address(0)
        );
        config = config_;
        // slither-disable-end reentrancy-no-eth events-maths

        termRepoId = keccak256(abi.encodePacked(termRepoId_));

        mintExposureCap = mintExposureCap_;

        mintingPaused = false;

        termContractPaired = false;
    }

    function pairTermContracts(
        address termRepoServicer_,
        address emitter_,
        address devopsMultisig_,
        address adminWallet_
    ) external onlyRole(INITIALIZER_ROLE) notTermContractPaired {
        emitter = emitter_;

        _grantRole(ADMIN_ROLE, adminWallet_);
        _grantRole(MINTER_ROLE, termRepoServicer_);
        _grantRole(BURNER_ROLE, termRepoServicer_);
        _grantRole(DEVOPS_ROLE, devopsMultisig_);

        ITermEventEmitter(emitter).emitTermRepoTokenInitialized(
            termRepoId,
            address(this),
            redemptionValue
        );
    }

    function resetMintExposureCap(
        uint256 mintExposureCap_
    ) external onlyRole(ADMIN_ROLE) {
        mintExposureCap = mintExposureCap_;
    }

    // ========================================================================
    // = ERC-20 Interface =====================================================
    // ========================================================================

    function name() public view returns (string memory) {
        return tokenName;
    }

    function symbol() public view returns (string memory) {
        return tokenSymbol;
    }

    function decimals() public view virtual returns (uint8) {
        return decimalPlaces;
    }

    function totalSupply() public view returns (uint256) {
        return totalTokenSupply;
    }

    function balanceOf(address account) public view returns (uint256) {
        return balances[account];
    }

    function transfer(address to, uint256 amount) public returns (bool) {
        require(to != address(0));
        require(balances[tx.accounts.dataAccount.key] >= amount);
        
        balances[tx.accounts.dataAccount.key] -= amount;
        balances[to] += amount;
        return true;
    }

    function allowance(address owner, address spender) public view returns (uint256) {
        return allowances[owner][spender];
    }

    function approve(address spender, uint256 amount) public returns (bool) {
        allowances[tx.accounts.dataAccount.key][spender] = amount;
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) public returns (bool) {
        require(to != address(0));
        require(balances[from] >= amount);
        require(allowances[from][tx.accounts.dataAccount.key] >= amount);
        
        balances[from] -= amount;
        balances[to] += amount;
        allowances[from][tx.accounts.dataAccount.key] -= amount;
        return true;
    }

    function _mint(address account, uint256 amount) internal {
        require(account != address(0));
        totalTokenSupply += amount;
        balances[account] += amount;
    }

    function _burn(address account, uint256 amount) internal {
        require(account != address(0));
        require(balances[account] >= amount);
        totalTokenSupply -= amount;
        balances[account] -= amount;
    }

    // ========================================================================
    // = Access Control =======================================================
    // ========================================================================

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return roleMembers[role][account];
    }

    function _grantRole(bytes32 role, address account) internal {
        roleMembers[role][account] = true;
        roleExists[role] = true;
    }

    // ========================================================================
    // = Interface/API ========================================================
    // ========================================================================

    /// @notice Calculates the total USD redemption value of all outstanding TermRepoTokens
    /// @return totalRedemptionValue The total redemption value of TermRepoTokens in USD
    function totalRedemptionValue() external view returns (uint256) {
        uint256 totalValue = truncate(
            mul_(
                Exp({mantissa: totalSupply() * expScale}),
                Exp({mantissa: redemptionValue})
            )
        );
        return totalValue;
    }

    /// @notice Burns TermRepoTokens held by an account
    /// @notice Reverts if caller does not have BURNER_ROLE
    /// @param account The address of account holding TermRepoTokens to burn
    /// @param amount The amount of TermRepoTokens to burn without decimal factor
    function burn(
        address account,
        uint256 amount
    ) external onlyRole(BURNER_ROLE) whileBurningNotPaused whileTermContractsNotPaused(ITermRepoServicer(config.termRepoServicer).termController()) {
        _burn(account, amount);
        mintExposureCap += amount;
    }

    /// @notice Burns TermRepoTokens held by an account and returns purchase redemption value of tokens burned
    /// @notice Reverts if caller does not have BURNER_ROLE
    /// @param account The address of account holding TermRepoTokens to burn
    /// @param amount The amount of TermRepoTokens to burn without decimal factor
    /// @return totalRedemptionValue Total redemption value of TermRepoTokens burned
    function burnAndReturnValue(
        address account,
        uint256 amount
    )
        external
        onlyRole(BURNER_ROLE)
        whileBurningNotPaused
        whileTermContractsNotPaused(ITermRepoServicer(config.termRepoServicer).termController())
        returns (uint256)
    {
        _burn(account, amount);
        mintExposureCap += amount;
        uint256 valueBurned = truncate(
            mul_(
                Exp({mantissa: amount * expScale}),
                Exp({mantissa: redemptionValue})
            )
        );
        return valueBurned;
    }

    /// @notice Mints TermRepoTokens in an amount equal to caller specified target redemption amount
    /// @notice The redemptionValue is the amount of purchase tokens redeemable per unit of TermRepoToken
    /// @notice Reverts if caller does not have MINTER_ROLE
    /// @param account The address of account to mint TermRepoTokens to
    /// @param redemptionAmount The target redemption amount to mint in TermRepoTokens
    /// @return numTokens The amount of Term Repo Tokens minted
    function mintRedemptionValue(
        address account,
        uint256 redemptionAmount
    )
        external
        whileMintingNotPaused
        whileTermContractsNotPaused(ITermRepoServicer(config.termRepoServicer).termController())
        onlyRole(MINTER_ROLE)
        returns (uint256)
    {
        uint256 numTokens = truncate(
            div_(
                Exp({mantissa: redemptionAmount * expScale}),
                Exp({mantissa: redemptionValue})
            )
        );
        _mint(account, numTokens);
        return numTokens;
    }

    /// @notice Mints an exact amount of TermRepoTokens
    /// @notice Reverts if caller does not have MINTER_ROLE
    /// @param account The address of account to mint TermRepoTokens to
    /// @param numTokens The exact number of term repo tokens to mint
    function mintTokens(
        address account,
        uint256 numTokens
    )
        external
        whileMintingNotPaused
        whileTermContractsNotPaused(ITermRepoServicer(config.termRepoServicer).termController())
        onlyRole(MINTER_ROLE)
        returns (uint256)
    {
        _mint(account, numTokens);
        uint256 redemptionValueMinted = truncate(
            mul_(
                Exp({mantissa: numTokens * expScale}),
                Exp({mantissa: redemptionValue})
            )
        );
        return redemptionValueMinted;
    }

    /// @notice Decrements the mintExposureCap
    /// @notice Reverts if caller does not have MINTER_ROLE
    /// @param supplyMinted The number of Tokens Minted
    function decrementMintExposureCap(
        uint256 supplyMinted
    ) external onlyRole(MINTER_ROLE) {
        require(supplyMinted <= mintExposureCap);
        mintExposureCap -= supplyMinted;
    }

    /// @return collateralTokens An array of collateral token addresses eligible to serve as collateral backing this repoToken
    /// @return maintenanceRatios An array of maintenance ratios applicable to each collateral token backing this repoToken
    function getCollateralRequirements()
        external
        view
        returns (
            address[] memory collateralTokens,
            uint256[] memory maintenanceRatios
        )
    {
        ITermRepoCollateralManager collateralManager = ITermRepoCollateralManager(
                config.termRepoCollateralManager
            );
        uint256 numOfCollateralTokens = uint256(
            collateralManager.numOfAcceptedCollateralTokens()
        );
        collateralTokens = new address[](numOfCollateralTokens);
        maintenanceRatios = new uint256[](numOfCollateralTokens);
        for (uint256 i = 0; i < numOfCollateralTokens; ++i) {
            collateralTokens[i] = collateralManager.collateralTokens(i);
            maintenanceRatios[i] = collateralManager
                .maintenanceCollateralRatios(collateralTokens[i]);
        }
    }

    // ========================================================================
    // = Pause Functions ======================================================
    // ========================================================================

    function pauseMinting() external onlyRole(ADMIN_ROLE) {
        mintingPaused = true;
        ITermEventEmitter(emitter).emitTermRepoTokenMintingPaused(termRepoId);
    }

    function unpauseMinting() external onlyRole(ADMIN_ROLE) {
        mintingPaused = false;
        ITermEventEmitter(emitter).emitTermRepoTokenMintingUnpaused(termRepoId);
    }

    function pauseBurning() external onlyRole(ADMIN_ROLE) {
        burningPaused = true;
        ITermEventEmitter(emitter).emitTermRepoTokenBurningPaused(termRepoId);
    }

    function unpauseBurning() external onlyRole(ADMIN_ROLE) {
        burningPaused = false;
        ITermEventEmitter(emitter).emitTermRepoTokenBurningUnpaused(termRepoId);
    }

    ///@dev required override by the OpenZeppelin UUPS module
    ///@param impl new impl address for proxy upgrade
    function _authorizeUpgrade(
        address impl
    ) internal onlyRole(DEVOPS_ROLE) {
        ITermEventEmitter(emitter).emitTermContractUpgraded(address(this), impl);
    }
}