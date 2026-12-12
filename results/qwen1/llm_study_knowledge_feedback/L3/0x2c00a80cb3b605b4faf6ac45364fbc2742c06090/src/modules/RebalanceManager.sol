import 'solana';

contract CoreAccess {
    address public admin;
    bool private _coreAccessInitialized;

    modifier onlyAdmin() {
        require(tx.accounts.dataAccount.key == admin, "not admin");
        _;
    }

    @payer(payer)
    @space(512)
    constructor(address admin_, AccountMeta payer) {
        if (admin_ != address(0)) {
            admin = admin_;
            _coreAccessInitialized = true;
        }
    }

    function _initializeCoreAccess(address admin_) internal {
        require(!_coreAccessInitialized, "initialized");
        admin = admin_;
        _coreAccessInitialized = true;
    }
}

enum RebalanceTrigger {
    Active,
    PassivePeriodic,
    PassiveRiskEvent
}

struct RebalanceBuy {
    address tokenIn;
    address tokenOut;
    uint64 amountIn;
    uint64 minAmountOut;
}

struct OndoTarget {
    address token;
    uint16 bps;
}

interface IRebalanceManager {}

@program_id("RebMgr1111111111111111111111111111111111111")
contract RebalanceManager is CoreAccess, IRebalanceManager {
    @mutableSigner
    AccountInfo dataAccount;
    @signer
    AccountInfo coreVaultSigner;

    address public coreVault;
    address public usdc;
    uint64 public rebalanceNonce;
    uint64 public minPassiveRebalanceInterval;
    uint64 public lastPassiveRebalanceAt;
    bytes32 public activeRebalanceId;
    mapping(bytes32 => address[]) private _rebalanceExpectedBuyTokens;
    mapping(bytes32 => uint64[]) private _rebalanceExpectedMinAmounts;
    mapping(bytes32 => RebalanceTrigger) public rebalanceTrigger;
    mapping(bytes32 => uint8) public rebalanceRiskLevel;
    mapping(bytes32 => bytes32) public rebalanceReasonHash;
    mapping(bytes32 => bool) public settledGroup;
    mapping(bytes32 => OndoTarget[]) private _pendingOndoTargets;
    bool private _rebalanceManagerInitialized;

    modifier onlyCoreVault() {
        _onlyCoreVault();
        _;
    }

    @payer(payer)
    @space(4096)
    constructor(address admin, address usdc_, AccountMeta payer) CoreAccess(admin, payer) {
        if (admin != address(0)) _initializeRebalanceManager(usdc_);
    }

    function initialize(address admin, address usdc_) external {
        _initializeCoreAccess(admin);
        _initializeRebalanceManager(usdc_);
    }

    function _initializeRebalanceManager(address usdc_) internal {
        require(!_rebalanceManagerInitialized, "RebalanceManager: initialized");
        require(usdc_ != address(0), "RebalanceManager: zero usdc");
        _rebalanceManagerInitialized = true;
        usdc = usdc_;
    }

    function setCoreVault(address coreVault_) external onlyAdmin {
        require(coreVault_ != address(0), "RebalanceManager: zero core");
        coreVault = coreVault_;
    }

    function setPassiveRebalanceInterval(uint64 interval) external onlyAdmin {
        minPassiveRebalanceInterval = interval;
    }

    function prepareActiveRebalance(
        uint64 sellCount,
        uint64 buyCount,
        RebalanceBuy[] calldata buys,
        address[] calldata targetTokens,
        uint64[] calldata targetWeights
    ) external onlyCoreVault returns (bytes32 rbId) {
        require(activeRebalanceId == bytes32(0), "RebalanceManager: active");
        require(sellCount > 0 && buyCount > 0, "RebalanceManager: empty active");
        rbId = _newRebalanceId(sellCount, buyCount, RebalanceTrigger.Active);
        rebalanceTrigger[rbId] = RebalanceTrigger.Active;
        _saveExpectedBuys(rbId, buys);
        _validateTargets(targetTokens, targetWeights);
        activeRebalanceId = rbId;
    }

    function preparePassiveRebalance(
        uint64 sellCount,
        uint64 buyCount,
        RebalanceTrigger trigger,
        uint8 riskLevel,
        bytes32 reasonHash,
        RebalanceBuy[] calldata buys,
        address[] calldata targetTokens,
        uint64[] calldata targetWeights
    ) external onlyCoreVault returns (bytes32 rbId) {
        require(activeRebalanceId == bytes32(0), "RebalanceManager: active");
        _validatePassive(targetTokens.length, targetWeights.length, trigger);
        rbId = _newRebalanceId(sellCount, buyCount, trigger);
        lastPassiveRebalanceAt = uint64(block.timestamp);
        rebalanceTrigger[rbId] = trigger;
        rebalanceRiskLevel[rbId] = riskLevel;
        rebalanceReasonHash[rbId] = reasonHash;
        _validateTargets(targetTokens, targetWeights);
        _saveExpectedBuys(rbId, buys);
        activeRebalanceId = rbId;
    }

    function validateRebalanceFilled(bytes32 rbId, address[] calldata tokens, uint64[] calldata amounts)
        external
        view
    {
        _validateRebalanceFilled(rbId, tokens, amounts);
    }

    function _validateRebalanceFilled(bytes32 rbId, address[] calldata tokens, uint64[] calldata amounts)
        internal
        view
    {
        address[] storage expectedTokens = _rebalanceExpectedBuyTokens[rbId];
        uint64[] storage expectedAmounts = _rebalanceExpectedMinAmounts[rbId];
        for (uint64 i = 0; i < expectedTokens.length; ++i) {
            uint64 actualAmount = 0;
            for (uint64 j = 0; j < tokens.length; ++j) {
                if (tokens[j] == expectedTokens[i]) actualAmount += amounts[j];
            }
            require(actualAmount >= expectedAmounts[i], "RebalanceManager: partial fill");
        }
    }

    function _settleRebalanceInternal(bytes32 rbId) internal {
        _clearExpectedBuys(rbId);
        activeRebalanceId = bytes32(0);
    }

    function _settleRebalanceFailureInternal(bytes32 rbId) internal {
        _clearExpectedBuys(rbId);
        activeRebalanceId = bytes32(0);
    }

    function settleRebalanceComplete(
        bytes32 rbId,
        address[] calldata tokens,
        uint64[] calldata amounts
    ) external onlyCoreVault {
        if (settledGroup[rbId]) return;
        require(rbId == activeRebalanceId, "RebalanceManager: inactive rebalance");
        require(tokens.length == amounts.length, "RebalanceManager: length mismatch");
        _validateRebalanceFilled(rbId, tokens, amounts);
        settledGroup[rbId] = true;
        _settleRebalanceInternal(rbId);
    }

    function settleRebalanceFailed(bytes32 rbId) external onlyCoreVault {
        if (settledGroup[rbId]) return;
        require(rbId == activeRebalanceId, "RebalanceManager: inactive rebalance");
        settledGroup[rbId] = true;
        _settleRebalanceFailureInternal(rbId);
    }

    function isSettled(bytes32 rbId) external view returns (bool) {
        return settledGroup[rbId];
    }

    function savePendingOndoTargets(
        bytes32 rbId,
        address[] calldata targetTokens,
        uint64[] calldata targetWeights
    ) external onlyCoreVault {
        require(targetTokens.length == targetWeights.length, "RebalanceManager: length mismatch");
        delete _pendingOndoTargets[rbId];
        uint64 total = 0;
        for (uint64 i = 0; i < targetTokens.length; ++i) {
            require(targetTokens[i] != address(0), "RebalanceManager: zero target");
            require(targetWeights[i] <= uint64(type(uint16).max), "RebalanceManager: bad weight");
            for (uint64 j = 0; j < i; ++j) {
                require(targetTokens[i] != targetTokens[j], "RebalanceManager: duplicate");
            }
            total += targetWeights[i];
            _pendingOndoTargets[rbId].push(OndoTarget({ token: targetTokens[i], bps: uint16(targetWeights[i]) }));
        }
        require(total == 10_000, "RebalanceManager: bad total");
    }

    function getPendingOndoTargets(bytes32 rbId) external view returns (OndoTarget[] memory) {
        return _pendingOndoTargets[rbId];
    }

    function clearPendingOndoTargets(bytes32 rbId) external onlyCoreVault {
        _clearPendingOndoTargets(rbId);
    }

    function _clearPendingOndoTargets(bytes32 rbId) internal {
        delete _pendingOndoTargets[rbId];
    }

    function _validatePassive(uint64 targetTokenLength, uint64 targetWeightLength, RebalanceTrigger trigger)
        internal
        view
    {
        require(
            trigger == RebalanceTrigger.PassivePeriodic || trigger == RebalanceTrigger.PassiveRiskEvent,
            "RebalanceManager: bad trigger"
        );
        require(targetTokenLength == targetWeightLength, "RebalanceManager: length mismatch");
        if (trigger == RebalanceTrigger.PassivePeriodic && minPassiveRebalanceInterval > 0) {
            require(
                uint64(block.timestamp) >= lastPassiveRebalanceAt + minPassiveRebalanceInterval, "RebalanceManager: too soon"
            );
        }
    }

    function _newRebalanceId(uint64 sellCount, uint64 buyCount, RebalanceTrigger trigger) internal returns (bytes32) {
        return _rebalanceHash(coreVault, uint64(block.chainid), ++rebalanceNonce, sellCount, buyCount, trigger);
    }

    function _onlyCoreVault() internal view {
        require(coreVaultSigner.is_signer, "RebalanceManager: not signer");
        require(coreVaultSigner.key == coreVault, "RebalanceManager: not core");
    }

    function _rebalanceHash(
        address vault,
        uint64 chainId,
        uint64 nonce_,
        uint64 sellCount,
        uint64 buyCount,
        RebalanceTrigger trigger
    ) internal pure returns (bytes32 result) {
        result = keccak256(abi.encodePacked(vault, chainId, nonce_, sellCount, buyCount, uint8(trigger), bytes2("RB")));
    }

    function _validateTargets(address[] calldata targetTokens, uint64[] calldata targetWeights) internal pure {
        require(targetTokens.length == targetWeights.length, "RebalanceManager: length mismatch");
        uint64 total = 0;
        for (uint64 i = 0; i < targetTokens.length; ++i) {
            require(targetTokens[i] != address(0), "RebalanceManager: zero target");
            for (uint64 j = 0; j < i; ++j) {
                require(targetTokens[i] != targetTokens[j], "RebalanceManager: duplicate");
            }
            total += targetWeights[i];
        }
        require(total == 10_000, "RebalanceManager: bad weights");
    }

    function _saveExpectedBuys(bytes32 rbId, RebalanceBuy[] calldata buys) internal {
        for (uint64 i = 0; i < buys.length; ++i) {
            require(buys[i].tokenIn != address(0), "RebalanceManager: zero buy tokenIn");
            require(buys[i].tokenOut != address(0), "RebalanceManager: zero buy tokenOut");
            require(buys[i].tokenIn == usdc, "RebalanceManager: buy tokenIn");
            require(buys[i].amountIn > 0, "RebalanceManager: zero amount");
            _rebalanceExpectedBuyTokens[rbId].push(buys[i].tokenOut);
            _rebalanceExpectedMinAmounts[rbId].push(buys[i].minAmountOut);
        }
    }

    function _clearExpectedBuys(bytes32 rbId) internal {
        delete _rebalanceExpectedBuyTokens[rbId];
        delete _rebalanceExpectedMinAmounts[rbId];
    }
}