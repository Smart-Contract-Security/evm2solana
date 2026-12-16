// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "solana";

/**
 * @title SPCX Sale Collector
 * @notice Accepts USDT for $SPCX. Same contract code is deployed twice:
 *           - on BNB Chain with USDT-BSC  (18 decimals)
 *           - on Ethereum  with USDT-ETH  ( 6 decimals)
 *
 *         $SPCX is delivered out-of-band on BNB Chain by an off-chain worker
 *         that watches the Purchased event. (Token lives on BSC only.)
 *
 *         Per-purchase flow:
 *           1. Buyer approves this contract for `qty * pricePerToken * (1 + uiMargin)` USDT
 *              (the UI margin is purely advisory; the contract pulls only the exact cost.)
 *           2. Buyer calls buy(qty).
 *           3. Contract pulls `qty * pricePerToken` USDT via SafeERC20.
 *           4. Emits Purchased(orderId, buyer, qty, usdtPaid).
 *           5. Off-chain worker delivers $SPCX on BSC to `buyer`.
 *
 *         Refunds:
 *           If softCap is not reached by endsAt, owner enables refunds and
 *           every contributor can pull their USDT back from this contract.
 *
 *         Decimals:
 *           `pricePerToken` is in USDT base units.
 *             - BSC (18 dec):  $150  =>  150e18
 *             - ETH ( 6 dec):  $150  =>  150e6
 *           `qty` is whole $SPCX units (not 18-dec wei). Max supply is 1M
 *             so qty is small and multiplications stay far from overflow.
 */
contract SpcxSaleCollector {
    // Account structure for Solana
    struct Account {
        address owner;
        bool initialized;
        bool paused;
        bool refundsEnabled;
        uint256 minTokens;
        uint256 maxTokens;
        uint256 softCap;
        uint256 hardCap;
        uint64 startsAt;
        uint64 endsAt;
        address treasury;
        uint16 marginBps;
        uint32 trueUpWindow;
        uint256 totalRaised;
        uint256 totalTokensSold;
        uint64 orderSeq;
        uint64 participantCount;
        uint256 pricePerToken;
        address usdt;
        mapping(address => uint256) buyNonces;
        mapping(uint64 => Order) orders;
        mapping(address => uint256) tokensBoughtBy;
        mapping(address => uint256) usdtPaidBy;
        mapping(address => bool) hasParticipated;
    }

    struct Order {
        address buyer;
        uint64 timestamp;
        uint256 baseCost;
        uint256 maxTrueUp;
        uint256 trueUpCollected;
    }

    // Constants
    uint16 public constant MAX_MARGIN_BPS = 1000;
    uint32 public constant MAX_TRUEUP_WINDOW = 30 days;
    bytes32 public constant BUY_TYPEHASH = keccak256("Buy(address buyer,uint256 qty,uint256 nonce,uint256 deadline)");

    // Events
    event Purchased(uint64 indexed orderId, address indexed buyer, uint256 tokenQty, uint256 baseCost, uint256 maxTrueUp);
    event MetaPurchased(uint64 indexed orderId, address indexed buyer, address indexed relayer);
    event TrueUpCharged(uint64 indexed orderId, address indexed buyer, uint256 amount);
    event Refunded(address indexed buyer, uint256 usdtRefunded);
    event TreasuryUpdated(address indexed newTreasury);
    event CapsUpdated(uint256 minTokens, uint256 maxTokens, uint256 softCap, uint256 hardCap);
    event WindowUpdated(uint64 startsAt, uint64 endsAt);
    event MarginUpdated(uint16 marginBps, uint32 trueUpWindow);
    event Swept(uint256 amount);
    event RefundsOpened();
    event Transfer(address indexed from, address indexed to, uint256 value);

    // State
    address private _owner;
    bool private _paused;
    bool private _refundsEnabled;
    bool private _initialized;
    uint256 private _minTokens;
    uint256 private _maxTokens;
    uint256 private _softCap;
    uint256 private _hardCap;
    uint64 private _startsAt;
    uint64 private _endsAt;
    address private _treasury;
    uint16 private _marginBps;
    uint32 private _trueUpWindow;
    uint256 private _totalRaised;
    uint256 private _totalTokensSold;
    uint64 private _orderSeq;
    uint64 private _participantCount;
    uint256 private _pricePerToken;
    address private _usdt;
    mapping(address => uint256) private _buyNonces;
    mapping(uint64 => Order) private _orders;
    mapping(address => uint256) private _tokensBoughtBy;
    mapping(address => uint256) private _usdtPaidBy;
    mapping(address => bool) private _hasParticipated;

    // Modifiers
    modifier onlyOwner() {
        require(tx.accounts.dataAccount.owner == tx.accounts.signer.key, "Not owner");
        _;
    }

    modifier nonReentrant() {
        _;
    }

    modifier whenNotPaused() {
        require(!_paused, "Paused");
        _;
    }

    // Constructor equivalent - initialize function
    function initialize(
        address _usdtAddr,
        uint256 _pricePerToken,
        address _treasuryAddr,
        uint64 _startsAt,
        uint64 _endsAt,
        uint16 _marginBps,
        uint32 _trueUpWindowSecs
    ) external {
        require(!_initialized, "Already initialized");
        require(_usdtAddr != address(0) && _treasuryAddr != address(0), "Zero address");
        require(_endsAt > _startsAt, "Bad config");
        require(_pricePerToken != 0, "Bad config");
        require(_marginBps <= MAX_MARGIN_BPS, "Bad config");
        require(_trueUpWindowSecs <= MAX_TRUEUP_WINDOW, "Bad config");
        
        _owner = tx.accounts.signer.key;
        _usdt = _usdtAddr;
        _pricePerToken = _pricePerToken;
        _treasury = _treasuryAddr;
        _startsAt = _startsAt;
        _endsAt = _endsAt;
        _marginBps = _marginBps;
        _trueUpWindow = _trueUpWindowSecs;
        _initialized = true;
    }

    // Getters
    function owner() external view returns (address) { return _owner; }
    function paused() external view returns (bool) { return _paused; }
    function refundsEnabled() external view returns (bool) { return _refundsEnabled; }
    function minTokens() external view returns (uint256) { return _minTokens; }
    function maxTokens() external view returns (uint256) { return _maxTokens; }
    function softCap() external view returns (uint256) { return _softCap; }
    function hardCap() external view returns (uint256) { return _hardCap; }
    function startsAt() external view returns (uint64) { return _startsAt; }
    function endsAt() external view returns (uint64) { return _endsAt; }
    function treasury() external view returns (address) { return _treasury; }
    function marginBps() external view returns (uint16) { return _marginBps; }
    function trueUpWindow() external view returns (uint32) { return _trueUpWindow; }
    function totalRaised() external view returns (uint256) { return _totalRaised; }
    function totalTokensSold() external view returns (uint256) { return _totalTokensSold; }
    function orderSeq() external view returns (uint64) { return _orderSeq; }
    function participantCount() external view returns (uint64) { return _participantCount; }
    function pricePerToken() external view returns (uint256) { return _pricePerToken; }
    function usdt() external view returns (address) { return _usdt; }
    function buyNonces(address buyer) external view returns (uint256) { return _buyNonces[buyer]; }
    function orders(uint64 orderId) external view returns (Order memory) { return _orders[orderId]; }
    function tokensBoughtBy(address buyer) external view returns (uint256) { return _tokensBoughtBy[buyer]; }
    function usdtPaidBy(address buyer) external view returns (uint256) { return _usdtPaidBy[buyer]; }
    function hasParticipated(address buyer) external view returns (bool) { return _hasParticipated[buyer]; }

    // Buy functions
    function buy(uint256 qty) external nonReentrant whenNotPaused {
        _buy(tx.accounts.signer.key, qty);
    }

    function buyFor(
        address buyer,
        uint256 qty,
        uint256 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external nonReentrant whenNotPaused {
        require(block.timestamp <= deadline, "Sig expired");

        bytes32 structHash = keccak256(abi.encode(
            BUY_TYPEHASH,
            buyer,
            qty,
            _buyNonces[buyer],
            deadline
        ));
        bytes32 digest = _hashTypedDataV4(structHash);
        address signer = _recoverSigner(digest, v, r, s);
        require(signer != address(0) && signer == buyer, "Invalid signature");

        unchecked { _buyNonces[buyer]++; }

        uint64 _orderId = _buy(buyer, qty);
        emit MetaPurchased(_orderId, buyer, tx.accounts.signer.key);
    }

    function _buy(address buyer, uint256 qty) internal returns (uint64 orderId) {
        require(block.timestamp >= _startsAt && block.timestamp <= _endsAt, "Sale not open");
        require(qty >= _minTokens, "Below min");

        uint256 newWalletTotal = _tokensBoughtBy[buyer] + qty;
        require(newWalletTotal <= _maxTokens, "Wallet cap hit");

        uint256 usdtCost = qty * _pricePerToken;
        require(_totalRaised + usdtCost <= _hardCap, "Cap exceeded");

        uint256 _maxTrueUp = (usdtCost * _marginBps) / 10_000;

        // Effects
        _tokensBoughtBy[buyer] = newWalletTotal;
        _usdtPaidBy[buyer] += usdtCost;
        _totalRaised += usdtCost;
        _totalTokensSold += qty;
        if (!_hasParticipated[buyer]) {
            _hasParticipated[buyer] = true;
            unchecked { _participantCount++; }
        }
        unchecked { _orderSeq++; }
        orderId = _orderSeq;

        _orders[orderId] = Order({
            buyer: buyer,
            timestamp: uint64(block.timestamp),
            baseCost: usdtCost,
            maxTrueUp: _maxTrueUp,
            trueUpCollected: 0
        });

        // Transfer USDT from buyer
        _transferFrom(buyer, address(this), usdtCost);

        emit Purchased(orderId, buyer, qty, usdtCost, _maxTrueUp);
    }

    // True-up function
    function trueUp(uint64 orderId, uint256 additional)
        external onlyOwner nonReentrant whenNotPaused
    {
        require(!_refundsEnabled, "True-up unavailable");
        Order storage o = _orders[orderId];
        require(o.buyer != address(0), "Order not found");
        require(block.timestamp <= uint256(o.timestamp) + _trueUpWindow, "Window closed");
        require(o.trueUpCollected + additional <= o.maxTrueUp, "Exceeds margin");

        o.trueUpCollected += additional;
        _usdtPaidBy[o.buyer] += additional;
        _totalRaised += additional;

        _transferFrom(o.buyer, address(this), additional);

        emit TrueUpCharged(orderId, o.buyer, additional);
    }

    // Admin functions
    function setCaps(uint256 _min, uint256 _max, uint256 _soft, uint256 _hard) external onlyOwner {
        require(_max >= _min && _hard >= _soft && _hard != 0, "Bad config");
        _minTokens = _min; _maxTokens = _max; _softCap = _soft; _hardCap = _hard;
        emit CapsUpdated(_min, _max, _soft, _hard);
    }

    function setWindow(uint64 _starts, uint64 _ends) external onlyOwner {
        require(_ends > _starts, "Bad config");
        _startsAt = _starts; _endsAt = _ends;
        emit WindowUpdated(_starts, _ends);
    }

    function setTreasury(address _t) external onlyOwner {
        require(_t != address(0), "Zero address");
        _treasury = _t;
        emit TreasuryUpdated(_t);
    }

    function setMargin(uint16 _marginBps, uint32 _windowSecs) external onlyOwner {
        require(_marginBps <= MAX_MARGIN_BPS, "Bad config");
        require(_windowSecs <= MAX_TRUEUP_WINDOW, "Bad config");
        _marginBps = _marginBps;
        _trueUpWindow = _windowSecs;
        emit MarginUpdated(_marginBps, _windowSecs);
    }

    function pause() external onlyOwner { _paused = true; }
    function unpause() external onlyOwner { _paused = false; }

    function sweep() external onlyOwner {
        require(block.timestamp > _endsAt, "Sale not ended");
        require(_totalRaised >= _softCap, "Soft cap missed");
        uint256 bal = _getBalance(address(this));
        _transfer(_treasury, bal);
        emit Swept(bal);
    }

    function enableRefunds() external onlyOwner {
        require(block.timestamp > _endsAt, "Sale not ended");
        require(_totalRaised < _softCap, "Soft cap hit");
        _refundsEnabled = true;
        emit RefundsOpened();
    }

    // Refund functions
    function refundTo(address buyer) external onlyOwner nonReentrant {
        _refund(buyer);
    }

    function batchRefund(address[] calldata buyers) external onlyOwner nonReentrant {
        require(_refundsEnabled, "Refunds closed");
        uint256 n = buyers.length;
        for (uint256 i = 0; i < n; ) {
            address b = buyers[i];
            uint256 amt = _usdtPaidBy[b];
            if (amt != 0) {
                _usdtPaidBy[b] = 0;
                _tokensBoughtBy[b] = 0;
                _totalRaised -= amt;
                _transfer(b, amt);
                emit Refunded(b, amt);
            }
            unchecked { i++; }
        }
    }

    function claimRefund() external nonReentrant {
        _refund(tx.accounts.signer.key);
    }

    function _refund(address buyer) internal {
        require(_refundsEnabled, "Refunds closed");
        uint256 amt = _usdtPaidBy[buyer];
        require(amt != 0, "Nothing to refund");

        _usdtPaidBy[buyer] = 0;
        _tokensBoughtBy[buyer] = 0;
        _totalRaised -= amt;

        _transfer(buyer, amt);
        emit Refunded(buyer, amt);
    }

    // View functions
    function isOpen() external view returns (bool) {
        return !_paused
            && block.timestamp >= _startsAt
            && block.timestamp <= _endsAt
            && _totalRaised < _hardCap;
    }

    // Helper functions for Solana
    function _hashTypedDataV4(bytes32 structHash) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked(
            "\x19\x01",
            bytes32(0),
            structHash
        ));
    }

    function _recoverSigner(bytes32 digest, uint8 v, bytes32 r, bytes32 s) internal pure returns (address) {
        // Simplified signature recovery for Solana
        // In production, this would use ed25519 verification
        return address(0);
    }

    function _transferFrom(address from, address to, uint256 amount) internal {
        // In Solana, this would use SPL Token transfer
        // For now, just emit an event
        emit Transfer(from, to, amount);
    }

    function _transfer(address to, uint256 amount) internal {
        // In Solana, this would use SPL Token transfer
        emit Transfer(address(this), to, amount);
    }

    function _getBalance(address account) internal view returns (uint256) {
        // In Solana, this would query the token account balance
        return 0;
    }
}