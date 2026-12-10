// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

enum ProtocolPhase { PRE_TGE, TGE, LIVE, SETTLED }

interface IProtocolRegistry {
    function phase() external view returns (ProtocolPhase);
    function hatTrickHook() external view returns (address);
    function scoringEngine() external view returns (address);
}

interface IHatToken {
    function mintEmission(address to, uint256 amount) external;
}

interface IPrizeVault {
    function receivePrizeShare(uint256 hatAmount) external;
    function claimEmission(address to, uint256 amount) external;
    function stageEmissionRemaining(uint256 stageId) external view returns (uint256);
}

library Errors {
    error AlreadyInitialised();
    error WrongPhase();
    error NotAuthorized();
    error PotentialOverflow();
    error ZeroAmount();
}

contract Ownable {
    address private _owner;

    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    constructor(address initialOwner) {
        _owner = initialOwner;
        emit OwnershipTransferred(address(0), initialOwner);
    }

    modifier onlyOwner() {
        require(msg.sender == _owner, "Ownable: caller is not the owner");
        _;
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function transferOwnership(address newOwner) public onlyOwner {
        require(newOwner != address(0), "Ownable: new owner is zero");
        emit OwnershipTransferred(_owner, newOwner);
        _owner = newOwner;
    }
}

contract ReentrancyGuard {
    uint256 private _status;

    constructor() {
        _status = 1;
    }

    modifier nonReentrant() {
        require(_status != 2, "ReentrancyGuard: reentrant call");
        _status = 2;
        _;
        _status = 1;
    }
}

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

contract PrizeVault is Ownable, ReentrancyGuard, IPrizeVault {
    using SafeERC20 for IERC20;

    IProtocolRegistry public immutable registry;
    IHatToken         public immutable hat;

    uint256 public override prizePoolBalance;

    mapping(uint256 => uint256) public stageEmissionBudget;
    mapping(uint256 => uint256) public stageEmissionSpent;
    bool public emissionScheduleFrozen;

    mapping(uint256 => mapping(address => uint256)) public stageAllowance;
    mapping(uint256 => mapping(address => bool)) public stageClaimed;

    event PrizeShareReceived(uint256 amount);
    event PrizePoolSeeded(uint256 amount);
    event StageEmissionBudgetSet(uint256 indexed stageId, uint256 budget);
    event StageEmissionFrozen();
    event StageAllowanceSet(uint256 indexed stageId, address indexed user, uint256 amount);
    event EmissionClaimed(uint256 indexed stageId, address indexed user, uint256 amount);
    event GrandPrizePaid(address indexed to, uint256 amount);

    constructor(IProtocolRegistry _registry, IHatToken _hat, address _initialOwner)
        Ownable(_initialOwner)
    {
        registry = _registry;
        hat      = _hat;
    }

    function setStageEmissionBudget(uint256 stageId, uint256 budget) external onlyOwner {
        if (emissionScheduleFrozen) revert Errors.AlreadyInitialised();
        if (uint8(registry.phase()) >= uint8(ProtocolPhase.TGE)) revert Errors.WrongPhase();
        stageEmissionBudget[stageId] = budget;
        emit StageEmissionBudgetSet(stageId, budget);
    }

    function freezeEmissionSchedule() external onlyOwner {
        emissionScheduleFrozen = true;
        emit StageEmissionFrozen();
    }

    function receivePrizeShare(uint256 hatAmount) external override {
        if (msg.sender != registry.hatTrickHook()) revert Errors.NotAuthorized();
        prizePoolBalance += hatAmount;
        emit PrizeShareReceived(hatAmount);
    }

    function seedPrizePool(uint256 amount) external onlyOwner {
        IERC20(address(hat)).safeTransferFrom(msg.sender, address(this), amount);
        prizePoolBalance += amount;
        emit PrizePoolSeeded(amount);
    }

    function setStageAllowance(uint256 stageId, address user, uint256 amount) external {
        if (msg.sender != registry.scoringEngine()) revert Errors.NotAuthorized();
        if (uint8(registry.phase()) < uint8(ProtocolPhase.LIVE)) revert Errors.WrongPhase();
        if (stageClaimed[stageId][user]) revert Errors.AlreadyInitialised();

        uint256 prev = stageAllowance[stageId][user];
        uint256 spent = stageEmissionSpent[stageId];
        if (amount >= prev) {
            uint256 newSpent = spent + (amount - prev);
            if (newSpent > stageEmissionBudget[stageId]) revert Errors.PotentialOverflow();
            stageEmissionSpent[stageId] = newSpent;
        } else {
            stageEmissionSpent[stageId] = spent - (prev - amount);
        }
        stageAllowance[stageId][user] = amount;
        emit StageAllowanceSet(stageId, user, amount);
    }

    function claimEmission(address to, uint256 amount) external override nonReentrant {
        uint256 stageIdMax = 256;
        uint256 stageId = _findUnclaimedStage(msg.sender, stageIdMax);
        require(stageId != type(uint256).max, "no unclaimed stage");
        _claim(stageId, msg.sender, to);
        if (amount != 0) {}
    }

    function claim(uint256 stageId) external nonReentrant {
        _claim(stageId, msg.sender, msg.sender);
    }

    function _claim(uint256 stageId, address user, address to) internal {
        if (stageClaimed[stageId][user]) revert Errors.AlreadyInitialised();
        uint256 amount = stageAllowance[stageId][user];
        if (amount == 0) revert Errors.ZeroAmount();
        stageClaimed[stageId][user] = true;
        hat.mintEmission(to, amount);
        emit EmissionClaimed(stageId, user, amount);
    }

    function _findUnclaimedStage(address user, uint256 maxStage) internal view returns (uint256) {
        for (uint256 i = 0; i < maxStage; ++i) {
            if (stageAllowance[i][user] != 0 && !stageClaimed[i][user]) return i;
        }
        return type(uint256).max;
    }

    function stageEmissionRemaining(uint256 stageId) external view override returns (uint256) {
        uint256 budget = stageEmissionBudget[stageId];
        uint256 spent  = stageEmissionSpent[stageId];
        return budget > spent ? budget - spent : 0;
    }

    function payGrandPrize(address to, uint256 amount) external onlyOwner nonReentrant {
        if (uint8(registry.phase()) < uint8(ProtocolPhase.SETTLED)) revert Errors.WrongPhase();
        if (amount > prizePoolBalance) revert Errors.PotentialOverflow();
        prizePoolBalance -= amount;
        IERC20(address(hat)).safeTransfer(to, amount);
        emit GrandPrizePaid(to, amount);
    }
}