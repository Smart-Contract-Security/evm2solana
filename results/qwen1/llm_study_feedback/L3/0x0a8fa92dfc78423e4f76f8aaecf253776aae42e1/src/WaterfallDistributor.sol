// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

interface IERC20 {
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function transfer(address to, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}

@program_id("Waterfa11Distributor11111111111111111111111")
contract WaterfallDistributor {
    uint256 public constant TOTAL_BPS = 10_000;

    address private _owner;
    address private _pendingOwner;
    bool private _paused;
    bool private _entered;

    address public USDT;

    address[] private _recipients;
    uint256[] private _basisPoints;

    uint256 private _dustBalance;

    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    event OwnershipTransferStarted(address indexed previousOwner, address indexed newOwner);
    event Paused(address account);
    event Unpaused(address account);
    event Deposited(address indexed sender, uint256 amount);
    event RecipientPaid(address indexed recipient, uint256 amount);
    event Distributed(uint256 totalAmount, uint256 dustCarriedOver);
    event DustAccumulated(uint256 dustAmount);

    modifier onlyOwner(address signer) {
        require(signer == _owner);
        _;
    }

    modifier whenNotPaused() {
        require(!_paused);
        _;
    }

    modifier nonReentrant() {
        require(!_entered);
        _entered = true;
        _;
        _entered = false;
    }

    @payer(payer)
    constructor(
        address usdt,
        address[] memory recipients_,
        uint256[] memory bps,
        address payer,
        address signer
    ) {
        require(usdt != address(0));
        require(recipients_.length > 0);
        require(recipients_.length == bps.length);

        uint256 sum;
        uint256 len = recipients_.length;
        for (uint256 i; i < len; ++i) {
            require(recipients_[i] != address(0));
            require(bps[i] != 0);
            sum += bps[i];
        }
        require(sum == TOTAL_BPS);

        USDT = usdt;
        _recipients = recipients_;
        _basisPoints = bps;
        _owner = signer;
        emit OwnershipTransferred(address(0), signer);
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function pendingOwner() public view returns (address) {
        return _pendingOwner;
    }

    function paused() public view returns (bool) {
        return _paused;
    }

    function transferOwnership(address newOwner, address signer) external onlyOwner(signer) {
        require(newOwner != address(0));
        _pendingOwner = newOwner;
        emit OwnershipTransferStarted(_owner, newOwner);
    }

    function acceptOwnership(address signer) external {
        require(signer == _pendingOwner);
        address oldOwner = _owner;
        _owner = signer;
        _pendingOwner = address(0);
        emit OwnershipTransferred(oldOwner, signer);
    }

    function renounceOwnership(address signer) external onlyOwner(signer) {
        address oldOwner = _owner;
        _owner = address(0);
        _pendingOwner = address(0);
        emit OwnershipTransferred(oldOwner, address(0));
    }

    function deposit(uint256 amount, address signer) external whenNotPaused nonReentrant {
        require(amount != 0);
        _safeTransferFrom(USDT, signer, address(this), amount);
        emit Deposited(signer, amount);
        _distribute(_balanceOf(USDT, address(this)));
    }

    function flush() external whenNotPaused nonReentrant {
        uint256 balance = _balanceOf(USDT, address(this));
        if (balance == 0) return;
        _distribute(balance);
    }

    function pause(address signer) external onlyOwner(signer) {
        require(!_paused);
        _paused = true;
        emit Paused(signer);
    }

    function unpause(address signer) external onlyOwner(signer) {
        require(_paused);
        _paused = false;
        emit Unpaused(signer);
    }

    function recipients() external view returns (address[] memory) {
        return _recipients;
    }

    function basisPoints() external view returns (uint256[] memory) {
        return _basisPoints;
    }

    function dustBalance() external view returns (uint256) {
        return _dustBalance;
    }

    function recipientCount() external view returns (uint256) {
        return _recipients.length;
    }

    function _distribute(uint256 total) internal {
        uint256 paid;
        uint256 len = _recipients.length;
        for (uint256 i; i < len; ++i) {
            uint256 share = (total * _basisPoints[i]) / TOTAL_BPS;
            if (share != 0) {
                _safeTransfer(USDT, _recipients[i], share);
                emit RecipientPaid(_recipients[i], share);
                paid += share;
            }
        }
        uint256 dust = total - paid;
        _dustBalance = dust;
        if (dust != 0) emit DustAccumulated(dust);
        emit Distributed(total, dust);
    }

    function _safeTransferFrom(address token, address from, address to, uint256 amount) internal {
        IERC20(token).transferFrom{accounts: [token, from, to]}(from, to, amount);
    }

    function _safeTransfer(address token, address to, uint256 amount) internal {
        IERC20(token).transfer{accounts: [token, to]}(to, amount);
    }

    function _balanceOf(address token, address account) internal view returns (uint256) {
        return IERC20(token).balanceOf{accounts: [token, account]}(account);
    }
}