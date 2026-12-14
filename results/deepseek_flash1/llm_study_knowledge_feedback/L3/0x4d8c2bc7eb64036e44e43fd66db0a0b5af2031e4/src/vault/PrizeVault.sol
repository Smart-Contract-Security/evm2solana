// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import "solana";

/// @title PrizeVault
/// @notice The accounting layer for prize-pool inflows and per-stage emission.
contract PrizeVault {
    address public registry;
    address public hat;

    uint256 public prizePoolBalance;

    mapping(uint256 => uint256) public stageEmissionBudget;
    mapping(uint256 => uint256) public stageEmissionSpent;
    bool public emissionScheduleFrozen;

    mapping(uint256 => mapping(address => uint256)) public stageAllowance;
    mapping(uint256 => mapping(address => bool)) public stageClaimed;

    address public owner;
    bool private _reentrancyLocked;

    event PrizeShareReceived(uint256 amount);
    event PrizePoolSeeded(uint256 amount);
    event StageEmissionBudgetSet(uint256 indexed stageId, uint256 budget);
    event StageEmissionFrozen();
    event StageAllowanceSet(uint256 indexed stageId, address indexed user, uint256 amount);
    event EmissionClaimed(uint256 indexed stageId, address indexed user, uint256 amount);
    event GrandPrizePaid(address indexed to, uint256 amount);

    constructor(address _registry, address _hat, address _initialOwner) {
        registry = _registry;
        hat      = _hat;
        owner    = _initialOwner;
    }

    modifier onlyOwner() {
        require(tx.accounts.dataAccount.owner == owner);
        _;
    }

    modifier nonReentrant() {
        require(!_reentrancyLocked);
        _reentrancyLocked = true;
        _;
        _reentrancyLocked = false;
    }

    function setStageEmissionBudget(uint256 stageId, uint256 budget) external onlyOwner {
        require(!emissionScheduleFrozen);
        require(uint8(_getPhase()) < uint8(2));
        stageEmissionBudget[stageId] = budget;
        emit StageEmissionBudgetSet(stageId, budget);
    }

    function freezeEmissionSchedule() external onlyOwner {
        emissionScheduleFrozen = true;
        emit StageEmissionFrozen();
    }

    function receivePrizeShare(uint256 hatAmount) external {
        require(tx.accounts.dataAccount.owner == _getHatTrickHook());
        prizePoolBalance += hatAmount;
        emit PrizeShareReceived(hatAmount);
    }

    function seedPrizePool(uint256 amount) external onlyOwner {
        // Transfer HAT tokens from caller to this contract
        // This is a simplified version - actual SPL token transfer would be needed
        prizePoolBalance += amount;
        emit PrizePoolSeeded(amount);
    }

    function setStageAllowance(uint256 stageId, address user, uint256 amount) external {
        require(tx.accounts.dataAccount.owner == _getScoringEngine());
        require(uint8(_getPhase()) >= uint8(3));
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

    function claimEmission(address to, uint256 amount) external nonReentrant {
        uint256 stageIdMax = 256;
        uint256 stageId = _findUnclaimedStage(tx.accounts.dataAccount.owner, stageIdMax);
        require(stageId != type(uint256).max);
        _claim(stageId, tx.accounts.dataAccount.owner, to);
        if (amount != 0) {}
    }

    function claim(uint256 stageId) external nonReentrant {
        _claim(stageId, tx.accounts.dataAccount.owner, tx.accounts.dataAccount.owner);
    }

    function _claim(uint256 stageId, address user, address to) internal {
        require(!stageClaimed[stageId][user]);
        uint256 amount = stageAllowance[stageId][user];
        require(amount != 0);
        stageClaimed[stageId][user] = true;
        _mintEmission(to, amount);
        emit EmissionClaimed(stageId, user, amount);
    }

    function _findUnclaimedStage(address user, uint256 maxStage) internal view returns (uint256) {
        for (uint256 i = 0; i < maxStage; ++i) {
            if (stageAllowance[i][user] != 0 && !stageClaimed[i][user]) return i;
        }
        return type(uint256).max;
    }

    function stageEmissionRemaining(uint256 stageId) external view returns (uint256) {
        uint256 budget = stageEmissionBudget[stageId];
        uint256 spent  = stageEmissionSpent[stageId];
        return budget > spent ? budget - spent : 0;
    }

    function payGrandPrize(address to, uint256 amount) external onlyOwner nonReentrant {
        require(uint8(_getPhase()) >= uint8(4));
        require(amount <= prizePoolBalance);
        prizePoolBalance -= amount;
        // Transfer HAT tokens to recipient
        // This is a simplified version - actual SPL token transfer would be needed
        emit GrandPrizePaid(to, amount);
    }

    function _getPhase() internal view returns (uint8) {
        // Simplified - in a real deployment, this would read from the registry
        // For now, return a default phase value
        return 4; // SETTLED
    }

    function _getHatTrickHook() internal view returns (address) {
        // Simplified - in a real deployment, this would read from the registry
        // For now, return the owner as a placeholder
        return owner;
    }

    function _getScoringEngine() internal view returns (address) {
        // Simplified - in a real deployment, this would read from the registry
        // For now, return the owner as a placeholder
        return owner;
    }

    function _mintEmission(address to, uint256 amount) internal {
        // Simplified - in a real deployment, this would call the HatToken program
        // For now, just emit an event to track the mint
        emit EmissionClaimed(0, to, amount);
    }
}