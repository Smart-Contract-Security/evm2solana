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

interface IERC20 {
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

interface IPrizeVault {
    function prizePoolBalance() external view returns (uint256);
    function receivePrizeShare(uint256 hatAmount, address caller) external;
    function claimEmission(address to, uint256 amount, address caller) external;
    function stageEmissionRemaining(uint256 stageId) external view returns (uint256);
}

@program_id("PzV1tSo1anaProgram11111111111111111111")
contract PrizeVault is IPrizeVault {
    address public owner;
    address public registry;
    address public hat;

    uint256 public override prizePoolBalance;
    bool public emissionScheduleFrozen;

    mapping(uint256 => uint256) public stageEmissionBudget;
    mapping(uint256 => uint256) public stageEmissionSpent;

    mapping(uint256 => mapping(address => uint256)) public stageAllowance;
    mapping(uint256 => mapping(address => bool)) public stageClaimed;

    bool private _reentrancyGuard;

    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    event PrizeShareReceived(uint256 amount);
    event PrizePoolSeeded(uint256 amount);
    event StageEmissionBudgetSet(uint256 indexed stageId, uint256 budget);
    event StageEmissionFrozen();
    event StageAllowanceSet(uint256 indexed stageId, address indexed user, uint256 amount);
    event EmissionClaimed(uint256 indexed stageId, address indexed user, uint256 amount);
    event GrandPrizePaid(address indexed to, uint256 amount);

    modifier onlyOwner(address caller) {
        require(caller == owner);
        _;
    }

    modifier nonReentrant() {
        require(!_reentrancyGuard);
        _reentrancyGuard = true;
        _;
        _reentrancyGuard = false;
    }

    @payer(payer)
    @space(10240)
    constructor(address _registry, address _hat, address _initialOwner, address payer) {
        registry = _registry;
        hat = _hat;
        owner = _initialOwner;
        emit OwnershipTransferred(address(0), _initialOwner);
    }

    function setStageEmissionBudget(uint256 stageId, uint256 budget, address caller) external onlyOwner(caller) {
        require(!emissionScheduleFrozen);
        require(uint8(IProtocolRegistry(registry).phase()) < uint8(ProtocolPhase.TGE));
        stageEmissionBudget[stageId] = budget;
        emit StageEmissionBudgetSet(stageId, budget);
    }

    function freezeEmissionSchedule(address caller) external onlyOwner(caller) {
        emissionScheduleFrozen = true;
        emit StageEmissionFrozen();
    }

    function receivePrizeShare(uint256 hatAmount, address caller) external override {
        require(caller == IProtocolRegistry(registry).hatTrickHook());
        prizePoolBalance += hatAmount;
        emit PrizeShareReceived(hatAmount);
    }

    function seedPrizePool(uint256 amount, address caller) external onlyOwner(caller) {
        require(IERC20(hat).transferFrom(caller, address(this), amount));
        prizePoolBalance += amount;
        emit PrizePoolSeeded(amount);
    }

    function setStageAllowance(uint256 stageId, address user, uint256 amount, address caller) external {
        require(caller == IProtocolRegistry(registry).scoringEngine());
        require(uint8(IProtocolRegistry(registry).phase()) >= uint8(ProtocolPhase.LIVE));
        require(!stageClaimed[stageId][user]);

        uint256 prev = stageAllowance[stageId][user];
        uint256 spent = stageEmissionSpent[stageId];
        if (amount >= prev) {
            uint256 newSpent = spent + (amount - prev);
            require(newSpent <= stageEmissionBudget[stageId]);
            stageEmissionSpent[stageId] = newSpent;
        } else {
            stageEmissionSpent[stageId] = spent - (prev - amount);
        }
        stageAllowance[stageId][user] = amount;
        emit StageAllowanceSet(stageId, user, amount);
    }

    function claimEmission(address to, uint256 amount, address caller) external override nonReentrant {
        uint256 stageIdMax = 256;
        uint256 stageId = _findUnclaimedStage(caller, stageIdMax);
        require(stageId != type(uint256).max);
        _claim(stageId, caller, to);
        if (amount != 0) {}
    }

    function claim(uint256 stageId, address caller) external nonReentrant {
        _claim(stageId, caller, caller);
    }

    function _claim(uint256 stageId, address user, address to) internal {
        require(!stageClaimed[stageId][user]);
        uint256 amount = stageAllowance[stageId][user];
        require(amount != 0);
        stageClaimed[stageId][user] = true;
        IHatToken(hat).mintEmission(to, amount);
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
        uint256 spent = stageEmissionSpent[stageId];
        return budget > spent ? budget - spent : 0;
    }

    function payGrandPrize(address to, uint256 amount, address caller) external onlyOwner(caller) nonReentrant {
        require(uint8(IProtocolRegistry(registry).phase()) >= uint8(ProtocolPhase.SETTLED));
        require(amount <= prizePoolBalance);
        prizePoolBalance -= amount;
        require(IERC20(hat).transfer(to, amount));
        emit GrandPrizePaid(to, amount);
    }

    function transferOwnership(address newOwner, address caller) external onlyOwner(caller) {
        require(newOwner != address(0));
        emit OwnershipTransferred(owner, newOwner);
        owner = newOwner;
    }
}