// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

@program_id("WaterfallDistributor111111111111111111111111111")
contract WaterfallDistributor {
    uint256 public constant TOTAL_BPS = 10_000;

    address private _owner;
    address private _pendingOwner;
    bool private _paused;
    bool private _reentrancyEntered;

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

    error ZeroAddress();
    error EmptyRecipients();
    error LengthMismatch();
    error InvalidBasisPoints(uint256 sum);
    error ZeroBasisPoints();
    error ZeroAmount();
    error OwnableUnauthorizedAccount(address account);
    error EnforcedPause();
    error ExpectedPause();
    error ReentrancyGuardReentrantCall();
    error ERC20InsufficientBalance(address sender, uint256 balance, uint256 needed);
    error SafeERC20FailedOperation(address token);

    constructor(
        address usdt,
        address[] memory recipients_,
        uint256[] memory bps
    ) {
        if (usdt == address(0)) revert ZeroAddress();
        if (recipients_.length == 0) revert EmptyRecipients();
        if (recipients_.length != bps.length) revert LengthMismatch();

        uint256 sum;
        uint256 len = recipients_.length;
        for (uint256 i; i < len; ++i) {
            if (recipients_[i] == address(0)) revert ZeroAddress();
            if (bps[i] == 0) revert ZeroBasisPoints();
            sum += bps[i];
        }
        if (sum != TOTAL_BPS) revert InvalidBasisPoints(sum);

        USDT = usdt;
        _recipients = recipients_;
        _basisPoints = bps;
        _owner = msg.sender;
        emit OwnershipTransferred(address(0), msg.sender);
    }

    modifier onlyOwner() {
        if (msg.sender != _owner) revert OwnableUnauthorizedAccount(msg.sender);
        _;
    }

    modifier whenNotPaused() {
        if (_paused) revert EnforcedPause();
        _;
    }

    modifier nonReentrant() {
        if (_reentrancyEntered) revert ReentrancyGuardReentrantCall();
        _reentrancyEntered = true;
        _;
        _reentrancyEntered = false;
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

    function transferOwnership(address newOwner) public onlyOwner {
        if (newOwner == address(0)) revert ZeroAddress();
        _pendingOwner = newOwner;
        emit OwnershipTransferStarted(_owner, newOwner);
    }

    function acceptOwnership() public {
        if (msg.sender != _pendingOwner) revert OwnableUnauthorizedAccount(msg.sender);
        address oldOwner = _owner;
        _owner = msg.sender;
        _pendingOwner = address(0);
        emit OwnershipTransferred(oldOwner, msg.sender);
    }

    function renounceOwnership() public onlyOwner {
        emit OwnershipTransferred(_owner, address(0));
        _owner = address(0);
        _pendingOwner = address(0);
    }

    function deposit(uint256 amount) external whenNotPaused nonReentrant {
        if (amount == 0) revert ZeroAmount();
        _safeTransferFrom(USDT, msg.sender, address(this), amount);
        emit Deposited(msg.sender, amount);
        _distribute(_balanceOf(USDT, address(this)));
    }

    function flush() external whenNotPaused nonReentrant {
        uint256 balance = _balanceOf(USDT, address(this));
        if (balance == 0) return;
        _distribute(balance);
    }

    function pause() external onlyOwner {
        if (_paused) revert EnforcedPause();
        _paused = true;
        emit Paused(msg.sender);
    }

    function unpause() external onlyOwner {
        if (!_paused) revert ExpectedPause();
        _paused = false;
        emit Unpaused(msg.sender);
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

    function _balanceOf(address token, address account) internal returns (uint256) {
        (bool success, bytes memory data) = token.call(
            abi.encodeWithSignature("balanceOf(address)", account)
        );
        if (!success || data.length < 32) return 0;
        return abi.decode(data, (uint256));
    }

    function _safeTransfer(address token, address to, uint256 value) internal {
        (bool success, bytes memory data) = token.call(
            abi.encodeWithSignature("transfer(address,uint256)", to, value)
        );
        if (!success) revert SafeERC20FailedOperation(token);
        if (data.length > 0 && !abi.decode(data, (bool))) revert SafeERC20FailedOperation(token);
    }

    function _safeTransferFrom(address token, address from, address to, uint256 value) internal {
        (bool success, bytes memory data) = token.call(
            abi.encodeWithSignature("transferFrom(address,address,uint256)", from, to, value)
        );
        if (!success) revert SafeERC20FailedOperation(token);
        if (data.length > 0 && !abi.decode(data, (bool))) revert SafeERC20FailedOperation(token);
    }
}