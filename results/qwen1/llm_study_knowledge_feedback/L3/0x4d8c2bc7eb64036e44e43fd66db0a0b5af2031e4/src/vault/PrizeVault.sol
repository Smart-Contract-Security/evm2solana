contract PrizeVault {
    address public owner;
    address public registry;
    address public hat;

    uint64 public prizePoolBalance;

    mapping(uint64 => uint64) public stageEmissionBudget;
    mapping(uint64 => uint64) public stageEmissionSpent;
    bool public emissionScheduleFrozen;

    mapping(uint64 => mapping(address => uint64)) public stageAllowance;
    mapping(uint64 => mapping(address => bool)) public stageClaimed;

    event PrizeShareReceived(uint64 amount);
    event PrizePoolSeeded(uint64 amount);
    event StageEmissionBudgetSet(uint64 stageId, uint64 budget);
    event StageEmissionFrozen();
    event StageAllowanceSet(uint64 stageId, address user, uint64 amount);
    event EmissionClaimed(uint64 stageId, address user, uint64 amount);
    event GrandPrizePaid(address to, uint64 amount);

    modifier onlyOwner() {
        require(tx.accounts.owner.key == owner, "not owner");
        _;
    }

    @payer(payer)
    @space(8192)
    constructor(address _registry, address _hat, address _initialOwner) {
        owner = _initialOwner;
        registry = _registry;
        hat = _hat;
    }

    function setStageEmissionBudget(uint64 stageId, uint64 budget) external onlyOwner {
        require(!emissionScheduleFrozen, "frozen");
        stageEmissionBudget[stageId] = budget;
        emit StageEmissionBudgetSet(stageId, budget);
    }

    function freezeEmissionSchedule() external onlyOwner {
        emissionScheduleFrozen = true;
        emit StageEmissionFrozen();
    }

    function receivePrizeShare(uint64 hatAmount) external {
        prizePoolBalance += hatAmount;
        emit PrizeShareReceived(hatAmount);
    }

    function seedPrizePool(uint64 amount) external onlyOwner {
        prizePoolBalance += amount;
        emit PrizePoolSeeded(amount);
    }

    function setStageAllowance(uint64 stageId, address user, uint64 amount) external {
        require(!stageClaimed[stageId][user], "claimed");

        uint64 prev = stageAllowance[stageId][user];
        uint64 spent = stageEmissionSpent[stageId];
        if (amount >= prev) {
            uint64 newSpent = spent + (amount - prev);
            require(newSpent <= stageEmissionBudget[stageId], "over budget");
            stageEmissionSpent[stageId] = newSpent;
        } else {
            stageEmissionSpent[stageId] = spent - (prev - amount);
        }
        stageAllowance[stageId][user] = amount;
        emit StageAllowanceSet(stageId, user, amount);
    }

    function claimEmission(address to, uint64 amount) external {
        uint64 stageIdMax = 256;
        uint64 stageId = _findUnclaimedStage(tx.accounts.signer.key, stageIdMax);
        require(stageId != type(uint64).max, "no unclaimed stage");
        _claim(stageId, tx.accounts.signer.key, to);
        if (amount != 0) {}
    }

    function claim(uint64 stageId) external {
        _claim(stageId, tx.accounts.signer.key, tx.accounts.signer.key);
    }

    function _claim(uint64 stageId, address user, address to) internal {
        require(!stageClaimed[stageId][user], "already claimed");
        uint64 amount = stageAllowance[stageId][user];
        require(amount > 0, "zero amount");
        stageClaimed[stageId][user] = true;
        emit EmissionClaimed(stageId, user, amount);
    }

    function _findUnclaimedStage(address user, uint64 maxStage) internal view returns (uint64) {
        for (uint64 i = 0; i < maxStage; ++i) {
            if (stageAllowance[i][user] != 0 && !stageClaimed[i][user]) return i;
        }
        return type(uint64).max;
    }

    function stageEmissionRemaining(uint64 stageId) external view returns (uint64) {
        uint64 budget = stageEmissionBudget[stageId];
        uint64 spent  = stageEmissionSpent[stageId];
        return budget > spent ? budget - spent : 0;
    }

    function payGrandPrize(address to, uint64 amount) external onlyOwner {
        require(amount <= prizePoolBalance, "insufficient balance");
        prizePoolBalance -= amount;
        emit GrandPrizePaid(to, amount);
    }
}