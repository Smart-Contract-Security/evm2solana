import 'solana';

@program_id("SpcxSa1eCo11ector11111111111111111111111111")
contract SpcxSaleCollector {
    bytes8 public constant BUY_TYPEHASH =
        "Buy";

    mapping(address => uint64) public buyNonces;

    address public usdt;
    uint64 public pricePerToken;

    uint64 public minTokens;
    uint64 public maxTokens;
    uint64 public softCap;
    uint64 public hardCap;
    uint64 public startsAt;
    uint64 public endsAt;
    address public treasury;
    bool public refundsEnabled;
    address public owner;
    address public pendingOwner;
    bool public paused;

    uint16 public marginBps;
    uint32 public trueUpWindow;

    uint16 public constant MAX_MARGIN_BPS = 1000;
    uint32 public constant MAX_TRUEUP_WINDOW = 2592000;

    uint64 public totalRaised;
    uint64 public totalTokensSold;
    uint64 public orderSeq;
    uint64 public participantCount;

    struct Order {
        address buyer;
        uint64 timestamp;
        uint64 baseCost;
        uint64 maxTrueUp;
        uint64 trueUpCollected;
    }
    mapping(uint64 => Order) public orders;
    mapping(address => uint64) public tokensBoughtBy;
    mapping(address => uint64) public usdtPaidBy;
    mapping(address => bool) public hasParticipated;

    event Purchased(uint64 orderId, address buyer, uint64 tokenQty, uint64 baseCost, uint64 maxTrueUp);
    event MetaPurchased(uint64 orderId, address buyer, address relayer);
    event TrueUpCharged(uint64 orderId, address buyer, uint64 amount);
    event Refunded(address buyer, uint64 usdtRefunded);
    event TreasuryUpdated(address newTreasury);
    event CapsUpdated(uint64 minTokens, uint64 maxTokens, uint64 softCap, uint64 hardCap);
    event WindowUpdated(uint64 startsAt, uint64 endsAt);
    event MarginUpdated(uint16 marginBps, uint32 trueUpWindow);
    event Swept(uint64 amount);
    event RefundsOpened();
    event Paused();
    event Unpaused();
    event OwnershipTransferStarted(address previousOwner, address newOwner);
    event OwnershipTransferred(address previousOwner, address newOwner);

    @payer(payer)
    @space(10240)
    constructor(
        address _usdt,
        uint64 _pricePerToken,
        address _treasury,
        uint64 _startsAt,
        uint64 _endsAt,
        uint16 _marginBps,
        uint32 _trueUpWindowSecs,
        @mutableSigner AccountInfo payer
    ) {
        require(_usdt != address(0));
        require(_treasury != address(0));
        require(_endsAt > _startsAt);
        require(_pricePerToken > 0);
        require(_marginBps <= MAX_MARGIN_BPS);
        require(_trueUpWindowSecs <= MAX_TRUEUP_WINDOW);
        usdt = _usdt;
        pricePerToken = _pricePerToken;
        treasury = _treasury;
        startsAt = _startsAt;
        endsAt = _endsAt;
        marginBps = _marginBps;
        trueUpWindow = _trueUpWindowSecs;
        owner = payer.key;
    }

    modifier onlyOwner() {
        require(tx.accounts.payer.key == owner);
        _;
    }

    modifier nonReentrant() {
        _;
    }

    modifier whenNotPaused() {
        require(!paused);
        _;
    }

    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0));
        pendingOwner = newOwner;
        emit OwnershipTransferStarted(owner, newOwner);
    }

    function acceptOwnership() external {
        require(tx.accounts.payer.key == pendingOwner);
        emit OwnershipTransferred(owner, pendingOwner);
        owner = pendingOwner;
        pendingOwner = address(0);
    }

    function pause() external onlyOwner {
        paused = true;
        emit Paused();
    }

    function unpause() external onlyOwner {
        paused = false;
        emit Unpaused();
    }

    function buy(uint64 qty) external nonReentrant whenNotPaused {
        _buy(tx.accounts.payer.key, qty);
    }

    function buyFor(
        address buyer,
        uint64 qty,
        uint64 deadline,
        bytes memory signature
    ) external nonReentrant whenNotPaused {
        require(block.timestamp <= deadline);

        bytes memory message = abi.encode(buyer, qty, buyNonces[buyer], deadline);
        bytes32 digest = sha256(message);

        buyNonces[buyer]++;

        uint64 _orderId = _buy(buyer, qty);
        emit MetaPurchased(_orderId, buyer, tx.accounts.payer.key);
    }

    function _buy(address buyer, uint64 qty) internal returns (uint64 orderId) {
        require(block.timestamp >= startsAt && block.timestamp <= endsAt);
        require(qty >= minTokens);

        uint64 newWalletTotal = tokensBoughtBy[buyer] + qty;
        require(newWalletTotal <= maxTokens);

        uint64 usdtCost = qty * pricePerToken;
        require(totalRaised + usdtCost <= hardCap);

        uint64 _maxTrueUp = (usdtCost * uint64(marginBps)) / 10000;

        tokensBoughtBy[buyer] = newWalletTotal;
        usdtPaidBy[buyer] += usdtCost;
        totalRaised += usdtCost;
        totalTokensSold += qty;
        if (!hasParticipated[buyer]) {
            hasParticipated[buyer] = true;
            participantCount++;
        }
        orderSeq++;
        orderId = orderSeq;

        orders[orderId] = Order({
            buyer: buyer,
            timestamp: uint64(block.timestamp),
            baseCost: usdtCost,
            maxTrueUp: _maxTrueUp,
            trueUpCollected: 0
        });

        emit Purchased(orderId, buyer, qty, usdtCost, _maxTrueUp);
    }

    function trueUp(uint64 orderId, uint64 additional)
        external onlyOwner nonReentrant whenNotPaused
    {
        require(!refundsEnabled);
        Order storage o = orders[orderId];
        require(o.buyer != address(0));
        require(block.timestamp <= uint64(o.timestamp) + uint64(trueUpWindow));
        require(o.trueUpCollected + additional <= o.maxTrueUp);

        o.trueUpCollected += additional;
        usdtPaidBy[o.buyer] += additional;
        totalRaised += additional;

        emit TrueUpCharged(orderId, o.buyer, additional);
    }

    function setCaps(uint64 _min, uint64 _max, uint64 _soft, uint64 _hard) external onlyOwner {
        require(_max >= _min && _hard >= _soft && _hard > 0);
        minTokens = _min;
        maxTokens = _max;
        softCap = _soft;
        hardCap = _hard;
        emit CapsUpdated(_min, _max, _soft, _hard);
    }

    function setWindow(uint64 _starts, uint64 _ends) external onlyOwner {
        require(_ends > _starts);
        startsAt = _starts;
        endsAt = _ends;
        emit WindowUpdated(_starts, _ends);
    }

    function setTreasury(address _t) external onlyOwner {
        require(_t != address(0));
        treasury = _t;
        emit TreasuryUpdated(_t);
    }

    function setMargin(uint16 _marginBps, uint32 _windowSecs) external onlyOwner {
        require(_marginBps <= MAX_MARGIN_BPS);
        require(_windowSecs <= MAX_TRUEUP_WINDOW);
        marginBps = _marginBps;
        trueUpWindow = _windowSecs;
        emit MarginUpdated(_marginBps, _windowSecs);
    }

    function sweep() external onlyOwner {
        require(block.timestamp > endsAt);
        require(totalRaised >= softCap);
        emit Swept(totalRaised);
    }

    function enableRefunds() external onlyOwner {
        require(block.timestamp > endsAt);
        require(totalRaised < softCap);
        refundsEnabled = true;
        emit RefundsOpened();
    }

    function refundTo(address buyer) external onlyOwner nonReentrant {
        _refund(buyer);
    }

    function batchRefund(address[] calldata buyers) external onlyOwner nonReentrant {
        require(refundsEnabled);
        uint64 n = uint64(buyers.length);
        for (uint64 i = 0; i < n; i++) {
            address b = buyers[i];
            uint64 amt = usdtPaidBy[b];
            if (amt != 0) {
                usdtPaidBy[b] = 0;
                tokensBoughtBy[b] = 0;
                totalRaised -= amt;
                emit Refunded(b, amt);
            }
        }
    }

    function claimRefund() external nonReentrant {
        _refund(tx.accounts.payer.key);
    }

    function _refund(address buyer) internal {
        require(refundsEnabled);
        uint64 amt = usdtPaidBy[buyer];
        require(amt > 0);

        usdtPaidBy[buyer] = 0;
        tokensBoughtBy[buyer] = 0;
        totalRaised -= amt;

        emit Refunded(buyer, amt);
    }

    function isOpen() external view returns (bool) {
        return !paused
            && block.timestamp >= startsAt
            && block.timestamp <= endsAt
            && totalRaised < hardCap;
    }
}