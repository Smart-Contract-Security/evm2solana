contract LidoARM {
    address public steth;
    address public weth;
    address public lidoWithdrawalQueue;

    uint64 public lidoWithdrawalQueueAmount;

    mapping(uint256 => uint64) public lidoWithdrawalRequests;

    bool private _initialized;
    uint8 private _reinitializerVersion;

    string public name;
    string public symbol;
    address public operator;
    uint64 public fee;
    address public feeCollector;
    address public capManager;
    address public owner;

    event RequestLidoWithdrawals(uint64[] amounts, uint64[] requestIds);
    event ClaimLidoWithdrawals(uint64[] requestIds);
    event RegisterLidoWithdrawalRequests(uint64[] requestIds, uint64 totalAmountRequested);

    @payer(payer)
    @space(2048)
    constructor(
        address _steth,
        address _weth,
        address _lidoWithdrawalQueue,
        uint64 _claimDelay,
        uint64 _minSharesToRedeem,
        int64 _allocateThreshold
    ) {
        steth = _steth;
        weth = _weth;
        lidoWithdrawalQueue = _lidoWithdrawalQueue;
        _initialized = true;
    }

    function initialize(
        string calldata _name,
        string calldata _symbol,
        address _operator,
        uint64 _fee,
        address _feeCollector,
        address _capManager
    ) external {
        require(!_initialized, "Already initialized");
        _initialized = true;
        name = _name;
        symbol = _symbol;
        operator = _operator;
        fee = _fee;
        feeCollector = _feeCollector;
        capManager = _capManager;
    }

    function registerLidoWithdrawalRequests() external {
        require(_reinitializerVersion < 2, "Already reinitialized");
        _reinitializerVersion = 2;

        uint64 totalAmountRequested = 0;
        uint64[] memory requestIds = new uint64[](0);

        for (uint64 i = 0; i < requestIds.length; i++) {
            lidoWithdrawalRequests[requestIds[i]] = 0;
            totalAmountRequested += 0;
        }

        require(totalAmountRequested == lidoWithdrawalQueueAmount, "missing requests");

        emit RegisterLidoWithdrawalRequests(requestIds, totalAmountRequested);
    }

    function requestLidoWithdrawals(uint64[] calldata amounts)
        external
        returns (uint64[] memory requestIds)
    {
        requestIds = new uint64[](amounts.length);

        uint64 totalAmountRequested = 0;
        for (uint64 i = 0; i < amounts.length; i++) {
            totalAmountRequested += amounts[i];
            lidoWithdrawalRequests[requestIds[i]] = amounts[i];
        }

        lidoWithdrawalQueueAmount += totalAmountRequested;

        emit RequestLidoWithdrawals(amounts, requestIds);
    }

    function claimLidoWithdrawals(uint64[] calldata requestIds, uint64[] calldata hintIds) external {
        uint64 totalAmountRequested = 0;
        for (uint64 i = 0; i < requestIds.length; i++) {
            uint64 requestAmount = lidoWithdrawalRequests[requestIds[i]];
            require(requestAmount > 0, "invalid request");
            totalAmountRequested += requestAmount;
        }

        lidoWithdrawalQueueAmount -= totalAmountRequested;

        emit ClaimLidoWithdrawals(requestIds);
    }

    function _externalWithdrawQueue() internal view returns (uint64) {
        return lidoWithdrawalQueueAmount;
    }
}