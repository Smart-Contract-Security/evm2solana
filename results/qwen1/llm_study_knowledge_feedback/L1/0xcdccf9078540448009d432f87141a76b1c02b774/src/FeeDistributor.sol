contract FeeDistributor {
    address public POOL_MANAGER;
    address public RARE_TOKEN;
    address public PROTOCOL_FEE_RECIPIENT;
    uint16 public totalFeeBPS;
    uint16 public maxSlippageBps;
    bool public conversionEnabled;
    uint16 public beneficiaryShareBPS;
    address public beneficiaryRegistry;
    mapping(address => bool) public approvedHooks;
    address public owner;

    event FeeConvertedAndDistributed(
        address liquidToken,
        address beneficiary,
        uint64 rareTotal,
        uint64 ethTotal,
        uint64 ethBen,
        uint64 ethProt
    );

    event FeeDistributedInRare(
        address liquidToken,
        address beneficiary,
        uint64 total,
        uint64 rareBen,
        uint64 rareProt,
        bytes32 reason
    );

    event FeeTransferFailed(address to, uint64 amount, bytes32 reason);
    event RareEthPoolKeyUpdated();
    event MaxSlippageBpsUpdated(uint16 oldVal, uint16 newVal);
    event ConversionEnabledUpdated(bool enabled);
    event BeneficiaryShareBpsUpdated(uint16 oldVal, uint16 newVal);
    event BeneficiaryRegistryUpdated(address oldVal, address newVal);
    event HookApprovalUpdated(address hook, bool approved);

    @payer(payer)
    constructor(
        address _owner,
        address _poolManager,
        address _rareToken,
        address _protocolFeeRecipient,
        uint16 _beneficiaryShareBPS,
        uint16 _totalFeeBPS
    ) {
        require(_protocolFeeRecipient != address(0));
        require(_beneficiaryShareBPS <= 10000);
        require(_totalFeeBPS <= 10000);

        bool anyV4Set = _poolManager != address(0) || _rareToken != address(0);
        if (anyV4Set) {
            require(_poolManager != address(0));
            require(_rareToken != address(0));
        }

        owner = _owner;
        POOL_MANAGER = _poolManager;
        RARE_TOKEN = _rareToken;
        PROTOCOL_FEE_RECIPIENT = _protocolFeeRecipient;
        totalFeeBPS = _totalFeeBPS;
        beneficiaryShareBPS = _beneficiaryShareBPS;
        maxSlippageBps = 100;
        conversionEnabled = true;
    }

    modifier onlyOwner() {
        require(tx.accounts.fee_payer.key == owner);
        _;
    }

    modifier onlyHook() {
        require(approvedHooks[tx.accounts.fee_payer.key]);
        _;
    }

    function notifyFee(
        address liquidToken,
        uint64 rareAmount
    ) external onlyHook {
        if (rareAmount == 0) return;

        address beneficiary = address(0);

        (uint64 rareBen, uint64 rareProt) = _split(rareAmount, beneficiary);

        bool canConvert = POOL_MANAGER != address(0) &&
            RARE_TOKEN != address(0) &&
            conversionEnabled;

        if (!canConvert) {
            _distributeRare(
                liquidToken,
                beneficiary,
                rareBen,
                rareProt,
                bytes32("CONVERSION_OFF")
            );
            return;
        }

        _distributeRare(
            liquidToken,
            beneficiary,
            rareBen,
            rareProt,
            bytes32("NO_CONVERT")
        );
    }

    function _distributeRare(
        address liquidToken,
        address beneficiary,
        uint64 rareBen,
        uint64 rareProt,
        bytes32 reason
    ) internal {
        if (beneficiary != address(0) && rareBen > 0) {
            // Transfer would go here via SPL token program
        } else {
            rareProt += rareBen;
            rareBen = 0;
        }

        emit FeeDistributedInRare(
            liquidToken,
            beneficiary,
            rareBen + rareProt,
            rareBen,
            rareProt,
            reason
        );
    }

    function _split(
        uint64 rareAmount,
        address beneficiary
    ) internal view returns (uint64 rareBen, uint64 rareProt) {
        uint16 benBps = beneficiaryShareBPS;
        if (beneficiary != address(0) && benBps > 0) {
            rareBen = uint64((uint128(rareAmount) * benBps) / 10000);
            rareProt = rareAmount - rareBen;
        } else {
            rareProt = rareAmount;
        }
    }

    function protocolFeeRecipient() external view returns (address) {
        return PROTOCOL_FEE_RECIPIENT;
    }

    function quoteFeeBreakdown(
        uint64
    ) external pure returns (uint64, uint64) {
        return (0, 0);
    }

    function distributeFees(
        uint64,
        address,
        address
    ) external returns (uint64, uint64, uint64) {
        return (0, 0, 0);
    }

    function setMaxSlippageBps(
        uint16 _maxSlippageBps
    ) external onlyOwner {
        require(_maxSlippageBps <= 10000);
        uint16 old = maxSlippageBps;
        maxSlippageBps = _maxSlippageBps;
        emit MaxSlippageBpsUpdated(old, _maxSlippageBps);
    }

    function setConversionEnabled(bool _enabled) external onlyOwner {
        conversionEnabled = _enabled;
        emit ConversionEnabledUpdated(_enabled);
    }

    function setBeneficiaryShareBPS(
        uint16 _beneficiaryShareBPS
    ) external onlyOwner {
        require(_beneficiaryShareBPS <= 10000);
        uint16 old = beneficiaryShareBPS;
        beneficiaryShareBPS = _beneficiaryShareBPS;
        emit BeneficiaryShareBpsUpdated(old, _beneficiaryShareBPS);
    }

    function setBeneficiaryRegistry(
        address _beneficiaryRegistry
    ) external onlyOwner {
        require(_beneficiaryRegistry != address(0));
        address old = beneficiaryRegistry;
        beneficiaryRegistry = _beneficiaryRegistry;
        emit BeneficiaryRegistryUpdated(old, _beneficiaryRegistry);
    }

    function setHookApproval(
        address hook,
        bool approved
    ) external onlyOwner {
        approvedHooks[hook] = approved;
        emit HookApprovalUpdated(hook, approved);
    }
}