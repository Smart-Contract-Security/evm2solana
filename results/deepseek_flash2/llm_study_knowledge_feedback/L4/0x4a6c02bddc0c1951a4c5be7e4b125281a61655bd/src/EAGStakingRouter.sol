// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {IEAGVaultFactory} from "./interfaces/IEAGVaultFactory.sol";
import {IDepositContract} from "./interfaces/IDepositContract.sol";
import {IEAGVaultOperator} from "./interfaces/IEAGVaultOperator.sol";
import {DepositDataLib} from "./base/DepositDataLib.sol";
import {DepositDataKeys} from "./base/DepositDataKeys.sol";
import {ConstantLib} from "./base/ConstantLib.sol";

/// @title EAGStakingRouter - Unified staking entry point
/// @notice Handles user deposits to activate validators, topUp existing validators,
///         and manages pre-registered deposit data. Each user gets a dedicated
///         EAGWithdrawVault deployed via CREATE2.
///
///         Deposit data is stored via deterministic inline-assembly slots
///         (`keccak256("EAGStakingRouter.depositData") || vaultIndex || entryIndex`)
///         for gas-efficient packing (Lido SigningKeys-style). This custom slot
///         namespace is probabilistically disjoint from the ERC-7201 main-storage
///         slot below, so the two layouts co-exist safely under the same proxy.
///
///         Upgradeable via TransparentUpgradeableProxy (OZ 5.x). All canonical state
///         lives under a single ERC-7201 namespaced slot (`eag.staking.router.main`).
///         `DEPOSIT_CONTRACT` is preserved as an immutable — immutables live in the
///         implementation bytecode and are re-baked on every new implementation, so
///         upgrades remain storage-safe but every new implementation MUST be deployed
///         with the correct beacon-chain deposit contract address (enforced by the
///         deployment script via a post-deploy assertion).
contract EAGStakingRouter {
    // ═══════════════════════════════════════════
    //                VERSION
    // ═══════════════════════════════════════════

    /// @notice Human-readable implementation version. Bump on every new implementation.
    uint64 public constant VERSION = 1;

    // ═══════════════════════════════════════════
    //                CONSTANTS
    // ═══════════════════════════════════════════

    /// @dev Storage namespace for assembly-based deposit data slots.
    ///      Kept local because it is a domain-specific storage layout identifier
    ///      rather than a shared protocol constant. Derived slots use a triplet
    ///      `keccak256(position || vaultIndex || entryIndex)` so they cannot
    ///      collide with the ERC-7201 main-storage slot below.
    bytes32 private constant DEPOSIT_DATA_POSITION = keccak256("EAGStakingRouter.depositData");

    // ═══════════════════════════════════════════
    //               IMMUTABLES
    // ═══════════════════════════════════════════

    /// @notice The Beacon Chain deposit contract
    /// @dev Immutable is safe in upgradeable contracts because it lives in the
    ///      implementation's bytecode, not storage. However, any future
    ///      implementation MUST be deployed with the same `_depositContract`
    ///      argument (the deployment script asserts equality before upgrade).
    address public immutable DEPOSIT_CONTRACT;

    // ═══════════════════════════════════════════
    //        ERC-7201 NAMESPACED STORAGE
    // ═══════════════════════════════════════════

    /// @custom:storage-location erc7201:eag.staking.router.main
    struct MainStorage {
        address operator;
        address vaultOperator;
        address EAGVaultFactory;
        uint256 nextVaultIndex;
        uint256 maxDepositDataCountPerCall;
        mapping(address => address) userVaults;
        mapping(address => uint256) userVaultIndex;
        /// @dev Total number of deposit data entries ever written for each vault
        mapping(uint256 => uint256) vaultDepositDataCount;
        /// @dev Next unconsumed entry index for each vault (advances on deposit)
        mapping(uint256 => uint256) vaultNextDepositDataIndex;
        /// @dev Tracks registered pubkey hashes to prevent duplicates across all vaults
        mapping(bytes32 => bool) registeredPubkeys;
        address owner;
        bool paused;
        bool reentrancyGuard;
        bool initialized;
    }

    /// @dev keccak256(abi.encode(uint256(keccak256("eag.staking.router.main")) - 1)) & ~bytes32(uint256(0xff))
    bytes32 private constant MAIN_STORAGE_SLOT =
        0xc71536bfe02bf3cb23771fb6ff264d8597c69e50d4f620148e5bef834cf19300;

    function _storage() private pure returns (MainStorage storage $) {
        assembly {
            $.slot := MAIN_STORAGE_SLOT
        }
    }

    // ═══════════════════════════════════════════
    //                MODIFIERS
    // ═══════════════════════════════════════════

    /// @notice Restricts access to the operator address
    modifier onlyOperator() {
        require(tx.accounts.operator.key == _storage().operator, "SenderNotOperator");
        _;
    }

    /// @notice Restricts access to the owner address
    modifier onlyOwner() {
        require(tx.accounts.owner.key == _storage().owner, "SenderNotOwner");
        _;
    }

    /// @notice Pause guard
    modifier whenNotPaused() {
        require(!_storage().paused, "DepositsPaused");
        _;
    }

    /// @notice Reentrancy guard
    modifier nonReentrant() {
        require(!_storage().reentrancyGuard, "ReentrancyGuard");
        _storage().reentrancyGuard = true;
        _;
        _storage().reentrancyGuard = false;
    }

    // ═══════════════════════════════════════════
    //               CONSTRUCTOR
    // ═══════════════════════════════════════════

    /// @notice Implementation constructor. Binds the Beacon Chain deposit contract
    ///         into immutable bytecode and locks the implementation against direct
    ///         initialization.
    /// @param _depositContract Beacon chain official deposit contract address
    /// @custom:oz-upgrades-unsafe-allow constructor state-variable-immutable
    constructor(address _depositContract) {
        require(_depositContract != address(0), "ZeroArgument");
        DEPOSIT_CONTRACT = _depositContract;
    }

    // ═══════════════════════════════════════════
    //              INITIALIZER
    // ═══════════════════════════════════════════

    /// @notice One-time proxy initializer. Mirrors the non-immutable portion of the
    ///         legacy constructor arguments.
    /// @param _initEAGVaultFactory EAGVaultFactory (proxy) address
    /// @param _initOwner Admin/owner address (can configure roles, pause, transfer ownership)
    /// @param _initOperator Operator address (can manage deposit data)
    /// @param _initVaultOperator EAGVaultOperator (proxy) address
    function initialize(
        address _initEAGVaultFactory,
        address _initOwner,
        address _initOperator,
        address _initVaultOperator
    ) external {
        require(!_storage().initialized, "AlreadyInitialized");
        require(_initEAGVaultFactory != address(0), "ZeroArgument");
        require(_initOwner != address(0), "ZeroArgument");
        require(_initOperator != address(0), "ZeroArgument");
        require(_initVaultOperator != address(0), "ZeroArgument");

        MainStorage storage $ = _storage();
        $.EAGVaultFactory = _initEAGVaultFactory;
        $.operator = _initOperator;
        $.vaultOperator = _initVaultOperator;
        $.owner = _initOwner;
        $.initialized = true;
    }

    // ═══════════════════════════════════════════
    //             VIEW FUNCTIONS
    // ═══════════════════════════════════════════

    function operator() external view returns (address) {
        return _storage().operator;
    }

    function EAGVaultFactory() external view returns (address) {
        return _storage().EAGVaultFactory;
    }

    function vaultOperator() external view returns (address) {
        return _storage().vaultOperator;
    }

    function nextVaultIndex() external view returns (uint256) {
        return _storage().nextVaultIndex;
    }

    function getUserVault(address _user) external view returns (address) {
        return _storage().userVaults[_user];
    }

    function availableDepositDataCount(uint256 _vaultIndex) external view returns (uint256) {
        MainStorage storage $ = _storage();
        return $.vaultDepositDataCount[_vaultIndex] - $.vaultNextDepositDataIndex[_vaultIndex];
    }

    function maxDepositDataCountPerCall() external view returns (uint256) {
        return _storage().maxDepositDataCountPerCall;
    }

    // ═══════════════════════════════════════════
    //           USER: DEPOSIT & TOP_UP
    // ═══════════════════════════════════════════

    /// @notice Deposit ETH to activate a validator
    /// @param _amount Amount of ETH to deposit
    function deposit(uint64 _amount) external payable whenNotPaused nonReentrant {
        // Must be exactly 32 ETH (activation only) OR at least 33 ETH (activation + >=1 ETH topUp),
        // and never exceed the per-call max of 2048 ETH. The in-between range (32, 33) is rejected
        // because the beacon chain requires topUp >= 1 ETH and partial amounts would revert inside
        // `_topUpValidator`, producing confusing UX.
        require(
            _amount == ConstantLib.ACTIVATION_DEPOSIT_AMOUNT
                || (_amount >= ConstantLib.ACTIVATION_DEPOSIT_AMOUNT + ConstantLib.MIN_TOP_UP_AMOUNT
                    && _amount <= ConstantLib.MAX_DEPOSIT_AMOUNT),
            "InvalidDepositAmount"
        );
        require(_amount % 1 gwei == 0, "AmountNotGweiAligned");

        MainStorage storage $ = _storage();
        address user = tx.accounts.user.key;
        address vaultAddr = $.userVaults[user];
        uint256 vaultIndex;

        if (vaultAddr == address(0)) {
            vaultIndex = $.nextVaultIndex;
            $.nextVaultIndex++;

            vaultAddr = IEAGVaultFactory($.EAGVaultFactory).deployVault(vaultIndex, user, $.vaultOperator);

            $.userVaults[user] = vaultAddr;
            $.userVaultIndex[user] = vaultIndex;
        } else {
            vaultIndex = $.userVaultIndex[user];
        }

        uint256 nextIdx = $.vaultNextDepositDataIndex[vaultIndex];
        require(nextIdx < $.vaultDepositDataCount[vaultIndex], "InsufficientDepositData");

        (bytes memory pubkey, bytes memory signature) =
            DepositDataKeys.loadEntry(DEPOSIT_DATA_POSITION, vaultIndex, nextIdx);

        bytes32 pubkeyHash = keccak256(pubkey);
        $.vaultNextDepositDataIndex[vaultIndex] = nextIdx + 1;

        IEAGVaultOperator($.vaultOperator).registerValidator(pubkeyHash, vaultAddr, _amount);

        uint64 depositCountBefore = _getDepositCount();

        bytes32 wc = _withdrawalCredentials(vaultAddr);
        bytes32 depositDataRoot =
            DepositDataLib.computeActivationDepositDataRoot(pubkey, ConstantLib.ACTIVATION_DEPOSIT_AMOUNT, wc, signature);

        IDepositContract(DEPOSIT_CONTRACT).deposit{value: ConstantLib.ACTIVATION_DEPOSIT_AMOUNT}(
            pubkey, abi.encodePacked(wc), signature, depositDataRoot
        );

        uint256 topUpAmount = _amount - ConstantLib.ACTIVATION_DEPOSIT_AMOUNT;
        if (topUpAmount > 0) {
            _topUpValidator(pubkey, topUpAmount, wc);
        }

        require(
            _getDepositCount() - depositCountBefore == (topUpAmount > 0 ? 2 : 1),
            "DepositCountMismatch"
        );

        emit ValidatorDeposited(user, vaultAddr, _amount, pubkey);
    }

    /// @notice Top up an existing validator
    /// @param _pubkey Validator BLS public key (48 bytes)
    /// @param _amount Amount of ETH to top up
    function topUp(bytes calldata _pubkey, uint64 _amount) external payable whenNotPaused nonReentrant {
        require(_amount != 0, "ZeroArgument");
        require(_amount <= ConstantLib.MAX_DEPOSIT_AMOUNT, "DepositAboveMaximum");
        require(_amount % 1 gwei == 0, "AmountNotGweiAligned");
        require(_pubkey.length == ConstantLib.PUBLIC_KEY_LENGTH, "InvalidPubkeyLength");

        MainStorage storage $ = _storage();
        address user = tx.accounts.user.key;
        address vaultAddr = $.userVaults[user];
        require(vaultAddr != address(0), "NoVaultAssigned");

        bytes32 wc = _withdrawalCredentials(vaultAddr);
        _topUpValidator(_pubkey, _amount, wc);

        emit ValidatorTopUp(user, vaultAddr, _pubkey, _amount);
    }

    // ═══════════════════════════════════════════
    //          VAULT CALLBACK
    // ═══════════════════════════════════════════

    /// @notice Handle vault owner change callback
    /// @param _oldOwner Previous owner address
    /// @param _newOwner New owner address
    function onVaultOwnerChanged(address _oldOwner, address _newOwner) external nonReentrant {
        require(_newOwner != address(0), "ZeroArgument");
        require(_oldOwner != _newOwner, "RepeatedArgument");

        MainStorage storage $ = _storage();
        require(
            IEAGVaultFactory($.EAGVaultFactory).isRealVault(tx.accounts.vault.key),
            "SenderNotRealVault"
        );
        require($.userVaults[_oldOwner] == tx.accounts.vault.key, "VaultOwnerMismatch");
        require($.userVaults[_newOwner] == address(0), "NewOwnerAlreadyHasVault");

        uint256 idx = $.userVaultIndex[_oldOwner];
        delete $.userVaults[_oldOwner];
        delete $.userVaultIndex[_oldOwner];
        $.userVaults[_newOwner] = tx.accounts.vault.key;
        $.userVaultIndex[_newOwner] = idx;

        emit VaultOwnerSynced(tx.accounts.vault.key, _oldOwner, _newOwner, idx);
    }

    // ═══════════════════════════════════════════
    //     OPERATOR: DEPOSIT DATA MANAGEMENT
    // ═══════════════════════════════════════════

    /// @notice Add deposit data for a vault
    /// @param _vaultIndex Vault index
    /// @param _data Array of pre-deposit data
    function addDepositData(uint256 _vaultIndex, PreDepositData[] calldata _data) external onlyOperator {
        uint256 count = _data.length;
        require(count != 0, "ZeroArgument");
        MainStorage storage $ = _storage();
        require(
            $.maxDepositDataCountPerCall == 0 || count <= $.maxDepositDataCountPerCall,
            "ExceedsMaxDepositDataPerCall"
        );
        require(_vaultIndex <= $.nextVaultIndex + ConstantLib.MAX_DEPOSIT_DATA_AHEAD, "VaultIndexOutOfRange");

        address predictedVault = IEAGVaultFactory($.EAGVaultFactory).predictAddress(_vaultIndex);
        bytes32 wc = _withdrawalCredentials(predictedVault);
        uint256 startIndex = $.vaultDepositDataCount[_vaultIndex];

        for (uint256 i = 0; i < count;) {
            require(_data[i].pubkey.length == ConstantLib.PUBLIC_KEY_LENGTH, "InvalidPubkeyLength");
            require(_data[i].signature.length == ConstantLib.SIGNATURE_LENGTH, "InvalidSignatureLength");

            bytes memory pubkey = _data[i].pubkey;
            bytes memory signature = _data[i].signature;

            bytes32 expectedRoot =
                DepositDataLib.computeActivationDepositDataRoot(pubkey, ConstantLib.ACTIVATION_DEPOSIT_AMOUNT, wc, signature);
            require(expectedRoot == _data[i].depositDataRoot, "InvalidDepositDataRoot");

            bytes32 pubkeyHash = keccak256(pubkey);
            require(!$.registeredPubkeys[pubkeyHash], "DuplicatePubkey");
            $.registeredPubkeys[pubkeyHash] = true;

            DepositDataKeys.saveEntry(DEPOSIT_DATA_POSITION, _vaultIndex, startIndex + i, pubkey, signature);

            unchecked { ++i; }
        }

        $.vaultDepositDataCount[_vaultIndex] = startIndex + count;
        emit DepositDataAdded(_vaultIndex, count);
    }

    /// @notice Remove deposit data from a vault
    /// @param _vaultIndex Vault index
    /// @param _count Number of entries to remove
    function removeDepositData(uint256 _vaultIndex, uint256 _count) external onlyOperator {
        require(_count != 0, "ZeroArgument");
        MainStorage storage $ = _storage();
        uint256 total = $.vaultDepositDataCount[_vaultIndex];
        uint256 nextIdx = $.vaultNextDepositDataIndex[_vaultIndex];
        require(_count <= total - nextIdx, "InsufficientDepositData");

        for (uint256 i = 0; i < _count;) {
            uint256 lastIdx = total - 1 - i;
            bytes memory pubkey = DepositDataKeys.loadPubkey(DEPOSIT_DATA_POSITION, _vaultIndex, lastIdx);
            delete $.registeredPubkeys[keccak256(pubkey)];
            DepositDataKeys.clearEntry(DEPOSIT_DATA_POSITION, _vaultIndex, lastIdx);
            unchecked { ++i; }
        }

        $.vaultDepositDataCount[_vaultIndex] = total - _count;
        emit DepositDataRemoved(_vaultIndex, _count);
    }

    // ═══════════════════════════════════════════
    //    OWNER: GLOBAL CONFIG MANAGEMENT
    // ═══════════════════════════════════════════

    /// @notice Set the operator address
    /// @param newOperator New operator address
    function setOperator(address newOperator) external onlyOwner {
        require(newOperator != address(0), "ZeroArgument");
        MainStorage storage $ = _storage();
        require(newOperator != $.operator, "RepeatedArgument");
        $.operator = newOperator;
        emit OperatorChanged(newOperator);
    }

    /// @notice Set the maximum deposit data count per call
    /// @param _maxCount Maximum count
    function setMaxDepositDataCountPerCall(uint256 _maxCount) external onlyOwner {
        MainStorage storage $ = _storage();
        require(_maxCount != $.maxDepositDataCountPerCall, "RepeatedArgument");
        $.maxDepositDataCountPerCall = _maxCount;
        emit MaxDepositDataCountPerCallChanged(_maxCount);
    }

    // ═══════════════════════════════════════════
    //         OWNER: PAUSE / RESUME
    // ═══════════════════════════════════════════

    /// @notice Pause deposits
    function pauseDeposits() external onlyOwner {
        require(!_storage().paused, "DepositsAlreadyPaused");
        _storage().paused = true;
        emit DepositsPaused();
    }

    /// @notice Resume deposits
    function resumeDeposits() external onlyOwner {
        require(_storage().paused, "DepositsAlreadyResumed");
        _storage().paused = false;
        emit DepositsResumed();
    }

    // ═══════════════════════════════════════════
    //          OWNER: ASSET RECOVERY
    // ═══════════════════════════════════════════

    /// @notice Sweep excess ETH from the contract
    /// @param _to Recipient address
    /// @param _amount Amount to sweep
    function sweepETH(address payable _to, uint256 _amount) external onlyOwner nonReentrant {
        require(_to != address(0), "ZeroArgument");
        require(_amount > 0, "ZeroArgument");
        uint256 bal = tx.accounts.self.lamports;
        require(_amount <= bal, "InsufficientBalance");
        _to.transfer(_amount);
        emit ETHSwept(_to, _amount);
    }

    // ═══════════════════════════════════════════
    //          INTERNAL FUNCTIONS
    // ═══════════════════════════════════════════

    /// @notice Read and parse the current deposit count from the Beacon deposit contract
    /// @return The deposit count as uint64
    function _getDepositCount() internal view returns (uint64) {
        bytes memory data = IDepositContract(DEPOSIT_CONTRACT).get_deposit_count();
        uint64 count;
        for (uint256 i = 0; i < 8; i++) {
            count |= uint64(uint8(data[i])) << uint64(i * 8);
        }
        return count;
    }

    /// @notice Construct 0x02-type withdrawal credentials from a vault address
    /// @param _vault The vault contract address
    /// @return 32-byte withdrawal credentials with 0x02 prefix
    function _withdrawalCredentials(address _vault) internal pure returns (bytes32) {
        return bytes32(ConstantLib.WC_0X02_PREFIX | uint160(_vault));
    }

    /// @notice Top up a validator via zero-signature deposit
    /// @dev TopUp minimum is 1 ETH per Beacon chain rules
    /// @param _pubkey Validator BLS public key (48 bytes)
    /// @param _amount Amount to deposit in wei (must be >= 1 ETH)
    /// @param _wc Withdrawal credentials for the validator
    function _topUpValidator(bytes memory _pubkey, uint256 _amount, bytes32 _wc) internal {
        require(_amount >= ConstantLib.MIN_TOP_UP_AMOUNT, "DepositBelowMinimum");
        bytes32 depositDataRoot = DepositDataLib.computeTopUpDepositDataRoot(_pubkey, _amount, _wc);
        bytes memory zeroSignature = new bytes(ConstantLib.SIGNATURE_LENGTH);
        IDepositContract(DEPOSIT_CONTRACT).deposit{value: _amount}(
            _pubkey, abi.encodePacked(_wc), zeroSignature, depositDataRoot
        );
    }

    // ═══════════════════════════════════════════
    //                EVENTS
    // ═══════════════════════════════════════════

    event ValidatorDeposited(address indexed user, address indexed vault, uint256 amount, bytes pubkey);
    event ValidatorTopUp(address indexed user, address indexed vault, bytes pubkey, uint256 amount);
    event VaultOwnerSynced(address indexed vault, address indexed oldOwner, address indexed newOwner, uint256 vaultIndex);
    event DepositDataAdded(uint256 indexed vaultIndex, uint256 count);
    event DepositDataRemoved(uint256 indexed vaultIndex, uint256 count);
    event OperatorChanged(address indexed newOperator);
    event MaxDepositDataCountPerCallChanged(uint256 newMaxCount);
    event DepositsPaused();
    event DepositsResumed();
    event ETHSwept(address indexed to, uint256 amount);
}

/// @notice Pre-deposit data structure
struct PreDepositData {
    bytes pubkey;
    bytes signature;
    bytes32 depositDataRoot;
}