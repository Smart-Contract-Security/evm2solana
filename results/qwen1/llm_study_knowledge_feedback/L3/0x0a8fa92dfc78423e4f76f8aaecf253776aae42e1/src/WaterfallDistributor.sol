import 'solana';

@program_id("WaterfallDistributor1111111111111111111111111")
contract WaterfallDistributor {
    uint64 public constant TOTAL_BPS = 10_000;

    address public USDT;
    address[] private _recipients;
    uint64[] private _basisPoints;
    uint64 private _dustBalance;
    bool private _paused;
    address private _owner;
    address private _pendingOwner;
    bool private _entered;

    event Deposited(address sender, uint64 amount);
    event RecipientPaid(address recipient, uint64 amount);
    event Distributed(uint64 totalAmount, uint64 dustCarriedOver);
    event DustAccumulated(uint64 dustAmount);
    event OwnershipTransferred(address previousOwner, address newOwner);
    event Paused();
    event Unpaused();

    @payer(payer)
    @space(4096)
    constructor(
        address usdt,
        address[] memory recipients_,
        uint64[] memory bps
    ) {
        if (usdt == address(0)) revert();
        if (recipients_.length == 0) revert();
        if (recipients_.length != bps.length) revert();

        uint64 sum;
        uint64 len = uint64(recipients_.length);
        for (uint64 i = 0; i < len; ++i) {
            if (recipients_[i] == address(0)) revert();
            if (bps[i] == 0) revert();
            sum += bps[i];
        }
        if (sum != TOTAL_BPS) revert();

        USDT = usdt;
        _recipients = recipients_;
        _basisPoints = bps;
        _owner = tx.accounts.payer.key;
        emit OwnershipTransferred(address(0), _owner);
    }

    modifier onlyOwner() {
        if (tx.accounts.feePayer.key != _owner) revert();
        _;
    }

    modifier whenNotPaused() {
        if (_paused) revert();
        _;
    }

    modifier nonReentrant() {
        if (_entered) revert();
        _entered = true;
        _;
        _entered = false;
    }

    @account(tokenProgram)
    @account(usdtTokenAccount)
    function deposit(uint64 amount) external whenNotPaused nonReentrant {
        if (amount == 0) revert();
        address sender = tx.accounts.feePayer.key;
        IERC20(USDT).transferFrom{accounts: [tx.accounts.tokenProgram, tx.accounts.usdtTokenAccount]}(sender, tx.accounts.dataAccount.key, amount);
        emit Deposited(sender, amount);
        _distribute(IERC20(USDT).balanceOf{accounts: [tx.accounts.tokenProgram, tx.accounts.usdtTokenAccount]}(tx.accounts.dataAccount.key));
    }

    @account(tokenProgram)
    @account(usdtTokenAccount)
    function flush() external whenNotPaused nonReentrant {
        uint64 balance = IERC20(USDT).balanceOf{accounts: [tx.accounts.tokenProgram, tx.accounts.usdtTokenAccount]}(tx.accounts.dataAccount.key);
        if (balance == 0) return;
        _distribute(balance);
    }

    function pause() external onlyOwner {
        _paused = true;
        emit Paused();
    }

    function unpause() external onlyOwner {
        _paused = false;
        emit Unpaused();
    }

    function transferOwnership(address newOwner) external onlyOwner {
        if (newOwner == address(0)) revert();
        _pendingOwner = newOwner;
    }

    function acceptOwnership() external {
        if (tx.accounts.feePayer.key != _pendingOwner) revert();
        emit OwnershipTransferred(_owner, _pendingOwner);
        _owner = _pendingOwner;
        _pendingOwner = address(0);
    }

    function owner() external view returns (address) {
        return _owner;
    }

    function pendingOwner() external view returns (address) {
        return _pendingOwner;
    }

    function paused() external view returns (bool) {
        return _paused;
    }

    function recipients() external view returns (address[] memory) {
        return _recipients;
    }

    function basisPoints() external view returns (uint64[] memory) {
        return _basisPoints;
    }

    function dustBalance() external view returns (uint64) {
        return _dustBalance;
    }

    function recipientCount() external view returns (uint64) {
        return uint64(_recipients.length);
    }

    @account(tokenProgram)
    @account(usdtTokenAccount)
    function _distribute(uint64 total) internal {
        uint64 paid;
        uint64 len = uint64(_recipients.length);
        for (uint64 i = 0; i < len; ++i) {
            uint64 share = uint64((uint128(total) * uint128(_basisPoints[i])) / uint128(TOTAL_BPS));
            if (share != 0) {
                IERC20(USDT).transfer{accounts: [tx.accounts.tokenProgram, tx.accounts.usdtTokenAccount]}(_recipients[i], share);
                emit RecipientPaid(_recipients[i], share);
                paid += share;
            }
        }
        uint64 dust = total - paid;
        _dustBalance = dust;
        if (dust != 0) emit DustAccumulated(dust);
        emit Distributed(total, dust);
    }
}

@program_id("IERC20ProgramId111111111111111111111111111")
interface IERC20 {
    @account(tokenProgram)
    @account(usdtTokenAccount)
    function transfer(address to, uint64 amount) external returns (bool);
    @account(tokenProgram)
    @account(usdtTokenAccount)
    function transferFrom(address from, address to, uint64 amount) external returns (bool);
    @account(tokenProgram)
    @account(usdtTokenAccount)
    function balanceOf(address account) external view returns (uint64);
}