// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

library SafeERC20 {
    function safeTransfer(IERC20 token, address to, uint256 value) internal {
        require(token.transfer(to, value), "SafeERC20: transfer failed");
    }
    function safeTransferFrom(IERC20 token, address from, address to, uint256 value) internal {
        require(token.transferFrom(from, to, value), "SafeERC20: transferFrom failed");
    }
}

abstract contract Ownable {
    address private _owner;
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    constructor(address initialOwner) {
        require(initialOwner != address(0), "Ownable: zero address");
        _owner = initialOwner;
        emit OwnershipTransferred(address(0), initialOwner);
    }
    modifier onlyOwner() {
        require(msg.sender == _owner, "Ownable: not owner");
        _;
    }
    function owner() public view virtual returns (address) { return _owner; }
    function renounceOwnership() public virtual onlyOwner {
        emit OwnershipTransferred(_owner, address(0));
        _owner = address(0);
    }
    function transferOwnership(address newOwner) public virtual onlyOwner {
        require(newOwner != address(0), "Ownable: zero address");
        emit OwnershipTransferred(_owner, newOwner);
        _owner = newOwner;
    }
}

abstract contract Ownable2Step is Ownable {
    address private _pendingOwner;
    event OwnershipTransferStarted(address indexed previousOwner, address indexed newOwner);
    constructor(address initialOwner) Ownable(initialOwner) {}
    function pendingOwner() public view returns (address) { return _pendingOwner; }
    function transferOwnership(address newOwner) public virtual override onlyOwner {
        _pendingOwner = newOwner;
        emit OwnershipTransferStarted(owner(), newOwner);
    }
    function acceptOwnership() public {
        require(msg.sender == _pendingOwner, "Ownable2Step: not pending owner");
        emit OwnershipTransferred(owner(), _pendingOwner);
        _owner_internal_set(_pendingOwner);
        _pendingOwner = address(0);
    }
    function _owner_internal_set(address newOwner) internal {
        // workaround since _owner is private in Ownable
        // We use a low-level approach or just re-implement
        assembly { sstore(0, newOwner) }
    }
}

abstract contract Pausable {
    bool private _paused;
    event Paused(address account);
    event Unpaused(address account);
    constructor() { _paused = false; }
    modifier whenNotPaused() { require(!_paused, "Pausable: paused"); _; }
    modifier whenPaused() { require(_paused, "Pausable: not paused"); _; }
    function paused() public view virtual returns (bool) { return _paused; }
    function _pause() internal virtual whenNotPaused { _paused = true; emit Paused(msg.sender); }
    function _unpause() internal virtual whenPaused { _paused = false; emit Unpaused(msg.sender); }
}

abstract contract ReentrancyGuard {
    uint256 private constant _NOT_ENTERED = 1;
    uint256 private constant _ENTERED = 2;
    uint256 private _status;
    constructor() { _status = _NOT_ENTERED; }
    modifier nonReentrant() {
        require(_status != _ENTERED, "ReentrancyGuard: reentrant call");
        _status = _ENTERED;
        _;
        _status = _NOT_ENTERED;
    }
}

abstract contract EIP712 {
    bytes32 private immutable _CACHED_DOMAIN_SEPARATOR;
    bytes32 private immutable _HASHED_NAME;
    bytes32 private immutable _HASHED_VERSION;
    bytes32 private constant _TYPE_HASH = keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)");
    constructor(string memory name, string memory version) {
        _HASHED_NAME = keccak256(bytes(name));
        _HASHED_VERSION = keccak256(bytes(version));
        _CACHED_DOMAIN_SEPARATOR = _buildDomainSeparator();
    }
    function _domainSeparatorV4() internal view returns (bytes32) {
        return _buildDomainSeparator();
    }
    function _buildDomainSeparator() private view returns (bytes32) {
        return keccak256(abi.encode(_TYPE_HASH, _HASHED_NAME, _HASHED_VERSION, block.chainid, address(this)));
    }
    function _hashTypedDataV4(bytes32 structHash) internal view returns (bytes32) {
        return keccak256(abi.encodePacked("\x19\x01", _domainSeparatorV4(), structHash));
    }
}

library ECDSA {
    error InvalidSignature();
    function recover(bytes32 hash, uint8 v, bytes32 r, bytes32 s) internal pure returns (address) {
        address signer = ecrecover(hash, v, r, s);
        if (signer == address(0)) revert InvalidSignature();
        return signer;
    }
}

contract SpcxSaleCollector is Ownable2Step, ReentrancyGuard, Pausable, EIP712 {
    using SafeERC20 for IERC20;

    bytes32 public constant BUY_TYPEHASH =
        keccak256("Buy(address buyer,uint256 qty,uint256 nonce,uint256 deadline)");

    mapping(address => uint256) public buyNonces;

    IERC20  public immutable usdt;
    uint256 public immutable pricePerToken;

    uint256 public minTokens;
    uint256 public maxTokens;
    uint256 public softCap;
    uint256 public hardCap;
    uint64  public startsAt;
    uint64  public endsAt;
    address public treasury;
    bool    public refundsEnabled;

    uint16  public marginBps;
    uint32  public trueUpWindow;

    uint16  public constant MAX_MARGIN_BPS    = 1000;
    uint32  public constant MAX_TRUEUP_WINDOW = 2592000;

    uint256 public totalRaised;
    uint256 public totalTokensSold;
    uint64  public orderSeq;
    uint64  public participantCount;

    struct Order {
        address buyer;
        uint64  timestamp;
        uint256 baseCost;
        uint256 maxTrueUp;
        uint256 trueUpCollected;
    }
    mapping(uint64 => Order)    public orders;
    mapping(address => uint256) public tokensBoughtBy;
    mapping(address => uint256) public usdtPaidBy;
    mapping(address => bool)    public hasParticipated;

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

    error SaleNotOpen();
    error CapExceeded();
    error BelowMin();
    error WalletCapHit();
    error SaleNotEnded();
    error SoftCapHit();
    error SoftCapMissed();
    error NothingToRefund();
    error RefundsClosed();
    error AddrZero();
    error BadConfig();
    error OrderNotFound();
    error TrueUpWindowClosed();
    error TrueUpExceedsMargin();
    error TrueUpUnavailable();
    error SigExpired();
    error InvalidSignature();

    constructor(
        address _usdt,
        uint256 _pricePerToken,
        address _treasury,
        uint64  _startsAt,
        uint64  _endsAt,
        uint16  _marginBps,
        uint32  _trueUpWindowSecs
    ) Ownable2Step(msg.sender) EIP712("SpcxSale", "1") {
        if (_usdt == address(0) || _treasury == address(0)) revert AddrZero();
        if (_endsAt <= _startsAt) revert BadConfig();
        if (_pricePerToken == 0) revert BadConfig();
        if (_marginBps > MAX_MARGIN_BPS) revert BadConfig();
        if (_trueUpWindowSecs > MAX_TRUEUP_WINDOW) revert BadConfig();
        usdt          = IERC20(_usdt);
        pricePerToken = _pricePerToken;
        treasury      = _treasury;
        startsAt      = _startsAt;
        endsAt        = _endsAt;
        marginBps     = _marginBps;
        trueUpWindow  = _trueUpWindowSecs;
    }

    function buy(uint256 qty) external nonReentrant whenNotPaused {
        _buy(msg.sender, qty);
    }

    function buyFor(
        address buyer,
        uint256 qty,
        uint256 deadline,
        uint8   v,
        bytes32 r,
        bytes32 s
    ) external nonReentrant whenNotPaused {
        if (block.timestamp > deadline) revert SigExpired();

        bytes32 structHash = keccak256(abi.encode(
            BUY_TYPEHASH,
            buyer,
            qty,
            buyNonces[buyer],
            deadline
        ));
        bytes32 digest = _hashTypedDataV4(structHash);
        address signer = ECDSA.recover(digest, v, r, s);
        if (signer == address(0) || signer != buyer) revert InvalidSignature();

        unchecked { buyNonces[buyer]++; }

        uint64 _orderId = _buy(buyer, qty);
        emit MetaPurchased(_orderId, buyer, msg.sender);
    }

    function _buy(address buyer, uint256 qty) internal returns (uint64 orderId) {
        if (block.timestamp < startsAt || block.timestamp > endsAt) revert SaleNotOpen();
        if (qty < minTokens) revert BelowMin();

        uint256 newWalletTotal = tokensBoughtBy[buyer] + qty;
        if (newWalletTotal > maxTokens) revert WalletCapHit();

        uint256 usdtCost = qty * pricePerToken;
        if (totalRaised + usdtCost > hardCap) revert CapExceeded();

        uint256 _maxTrueUp = (usdtCost * marginBps) / 10_000;

        tokensBoughtBy[buyer] = newWalletTotal;
        usdtPaidBy[buyer]    += usdtCost;
        totalRaised          += usdtCost;
        totalTokensSold      += qty;
        if (!hasParticipated[buyer]) {
            hasParticipated[buyer] = true;
            unchecked { participantCount++; }
        }
        unchecked { orderSeq++; }
        orderId = orderSeq;

        orders[orderId] = Order({
            buyer:           buyer,
            timestamp:       uint64(block.timestamp),
            baseCost:        usdtCost,
            maxTrueUp:       _maxTrueUp,
            trueUpCollected: 0
        });

        usdt.safeTransferFrom(buyer, address(this), usdtCost);

        emit Purchased(orderId, buyer, qty, usdtCost, _maxTrueUp);
    }

    function trueUp(uint64 orderId, uint256 additional)
        external onlyOwner nonReentrant whenNotPaused
    {
        if (refundsEnabled) revert TrueUpUnavailable();
        Order storage o = orders[orderId];
        if (o.buyer == address(0)) revert OrderNotFound();
        if (block.timestamp > uint256(o.timestamp) + trueUpWindow) revert TrueUpWindowClosed();
        if (o.trueUpCollected + additional > o.maxTrueUp) revert TrueUpExceedsMargin();

        o.trueUpCollected   += additional;
        usdtPaidBy[o.buyer] += additional;
        totalRaised         += additional;

        usdt.safeTransferFrom(o.buyer, address(this), additional);

        emit TrueUpCharged(orderId, o.buyer, additional);
    }

    function setCaps(uint256 _min, uint256 _max, uint256 _soft, uint256 _hard) external onlyOwner {
        if (_max < _min || _hard < _soft || _hard == 0) revert BadConfig();
        minTokens = _min; maxTokens = _max; softCap = _soft; hardCap = _hard;
        emit CapsUpdated(_min, _max, _soft, _hard);
    }

    function setWindow(uint64 _starts, uint64 _ends) external onlyOwner {
        if (_ends <= _starts) revert BadConfig();
        startsAt = _starts; endsAt = _ends;
        emit WindowUpdated(_starts, _ends);
    }

    function setTreasury(address _t) external onlyOwner {
        if (_t == address(0)) revert AddrZero();
        treasury = _t;
        emit TreasuryUpdated(_t);
    }

    function setMargin(uint16 _marginBps, uint32 _windowSecs) external onlyOwner {
        if (_marginBps > MAX_MARGIN_BPS) revert BadConfig();
        if (_windowSecs > MAX_TRUEUP_WINDOW) revert BadConfig();
        marginBps    = _marginBps;
        trueUpWindow = _windowSecs;
        emit MarginUpdated(_marginBps, _windowSecs);
    }

    function pause()   external onlyOwner { _pause(); }
    function unpause() external onlyOwner { _unpause(); }

    function sweep() external onlyOwner {
        if (block.timestamp <= endsAt) revert SaleNotEnded();
        if (totalRaised < softCap) revert SoftCapMissed();
        uint256 bal = usdt.balanceOf(address(this));
        usdt.safeTransfer(treasury, bal);
        emit Swept(bal);
    }

    function enableRefunds() external onlyOwner {
        if (block.timestamp <= endsAt) revert SaleNotEnded();
        if (totalRaised >= softCap) revert SoftCapHit();
        refundsEnabled = true;
        emit RefundsOpened();
    }

    function refundTo(address buyer) external onlyOwner nonReentrant {
        _refund(buyer);
    }

    function batchRefund(address[] calldata buyers) external onlyOwner nonReentrant {
        if (!refundsEnabled) revert RefundsClosed();
        uint256 n = buyers.length;
        for (uint256 i = 0; i < n; ) {
            address b = buyers[i];
            uint256 amt = usdtPaidBy[b];
            if (amt != 0) {
                usdtPaidBy[b]      = 0;
                tokensBoughtBy[b]  = 0;
                totalRaised       -= amt;
                usdt.safeTransfer(b, amt);
                emit Refunded(b, amt);
            }
            unchecked { i++; }
        }
    }

    function claimRefund() external nonReentrant {
        _refund(msg.sender);
    }

    function _refund(address buyer) internal {
        if (!refundsEnabled) revert RefundsClosed();
        uint256 amt = usdtPaidBy[buyer];
        if (amt == 0) revert NothingToRefund();

        usdtPaidBy[buyer]     = 0;
        tokensBoughtBy[buyer] = 0;
        totalRaised          -= amt;

        usdt.safeTransfer(buyer, amt);
        emit Refunded(buyer, amt);
    }

    function isOpen() external view returns (bool) {
        return !paused()
            && block.timestamp >= startsAt
            && block.timestamp <= endsAt
            && totalRaised < hardCap;
    }
}