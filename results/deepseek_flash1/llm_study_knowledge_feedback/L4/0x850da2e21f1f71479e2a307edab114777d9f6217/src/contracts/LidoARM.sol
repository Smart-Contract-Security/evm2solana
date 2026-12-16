// SPDX-License-Identifier: BUSL-1.1

import {SafeCast} from "@openzeppelin/contracts/utils/math/SafeCast.sol";

/**
 * @title Lido (stETH) Automated Redemption Manager (ARM)
 * @dev This implementation supports multiple Liquidity Providers (LPs) with single buy and sell prices.
 * It also integrates to a CapManager contract that caps the amount of assets a liquidity provider
 * can deposit and caps the ARM's total assets.
 * A performance fee is also collected on increases in the ARM's total assets.
 * @author Origin Protocol Inc
 */
contract LidoARM {
    /// @notice The address of the Lido stETH token
    address public steth;
    /// @notice The address of the Wrapped ETH (WETH) token
    address public weth;
    /// @notice The address of the Lido Withdrawal Queue contract
    address public lidoWithdrawalQueue;

    /// @notice The amount of stETH in the Lido Withdrawal Queue
    uint256 public lidoWithdrawalQueueAmount;

    /// @notice stores the requested amount for each Lido withdrawal
    mapping(uint256 id => uint256 amount) public lidoWithdrawalRequests;

    /// @notice The address of the account that can request and claim Lido withdrawals
    address public operator;

    /// @notice The performance fee collected by the feeCollector measured in basis points
    uint256 public fee;

    /// @notice The account that can collect the performance fee
    address public feeCollector;

    /// @notice The address of the CapManager contract
    address public capManager;

    /// @notice The name of the liquidity provider (LP) token
    string public name;

    /// @notice The symbol of the liquidity provider (LP) token
    string public symbol;

    /// @notice The delay in seconds before a user can claim a redeem from the request
    uint256 public claimDelay;

    /// @notice The minimum amount of shares to redeem from the active lending market
    uint256 public minSharesToRedeem;

    /// @notice The minimum amount of liquidity assets in excess of the ARM buffer before the ARM can allocate
    int256 public allocateThreshold;

    /// @notice The total assets in the ARM
    uint256 public totalAssets;

    /// @notice The buffer amount
    uint256 public buffer;

    /// @notice The owner of the contract
    address public owner;

    event RequestLidoWithdrawals(uint256[] amounts, uint256[] requestIds);
    event ClaimLidoWithdrawals(uint256[] requestIds);
    event RegisterLidoWithdrawalRequests(uint256[] requestIds, uint256 totalAmountRequested);

    /// @param _steth The address of the stETH token
    /// @param _weth The address of the WETH token
    /// @param _lidoWithdrawalQueue The address of the Lido's withdrawal queue contract
    /// @param _claimDelay The delay in seconds before a user can claim a redeem from the request
    /// @param _minSharesToRedeem The minimum amount of shares to redeem from the active lending market
    /// @param _allocateThreshold The minimum amount of liquidity assets in excess of the ARM buffer before
    /// the ARM can allocate to a active lending market.
    constructor(
        address _steth,
        address _weth,
        address _lidoWithdrawalQueue,
        uint256 _claimDelay,
        uint256 _minSharesToRedeem,
        int256 _allocateThreshold
    ) {
        steth = _steth;
        weth = _weth;
        lidoWithdrawalQueue = _lidoWithdrawalQueue;
        claimDelay = _claimDelay;
        minSharesToRedeem = _minSharesToRedeem;
        allocateThreshold = _allocateThreshold;
    }

    /// @notice Initialize the storage variables stored in the proxy contract.
    /// The deployer that calls initialize has to approve the ARM's proxy contract to transfer 1e12 WETH.
    /// @param _name The name of the liquidity provider (LP) token.
    /// @param _symbol The symbol of the liquidity provider (LP) token.
    /// @param _operator The address of the account that can request and claim Lido withdrawals.
    /// @param _fee The performance fee that is collected by the feeCollector measured in basis points (1/100th of a percent).
    /// 10,000 = 100% performance fee
    /// 1,500 = 15% performance fee
    /// @param _feeCollector The account that can collect the performance fee
    /// @param _capManager The address of the CapManager contract
    function initialize(
        string calldata _name,
        string calldata _symbol,
        address _operator,
        uint256 _fee,
        address _feeCollector,
        address _capManager
    ) external {
        require(msg.sender == owner, "LidoARM: not owner");
        name = _name;
        symbol = _symbol;
        operator = _operator;
        fee = _fee;
        feeCollector = _feeCollector;
        capManager = _capManager;
    }

    /**
     * @notice Register the Lido withdrawal requests to the ARM contract.
     * This can only be called once by the contract Owner.
     */
    function registerLidoWithdrawalRequests() external {
        require(msg.sender == owner, "LidoARM: not owner");
        uint256 totalAmountRequested = 0;
        // Get all the ARM's outstanding withdrawal requests
        uint256[] memory requestIds = getWithdrawalRequests(address(this));
        // Get the status of all the withdrawal requests. eg amount, owner, claimed status
        WithdrawalRequestStatus[] memory statuses = getWithdrawalStatus(requestIds);

        for (uint256 i = 0; i < requestIds.length; i++) {
            // The following should always be true given the requestIds came from calling getWithdrawalRequests
            require(statuses[i].isClaimed == false, "LidoARM: already claimed");
            require(statuses[i].owner == address(this), "LidoARM: not owner");

            // Store the amount of stETH of each Lido withdraw request
            lidoWithdrawalRequests[requestIds[i]] = statuses[i].amountOfStETH;
            totalAmountRequested += statuses[i].amountOfStETH;
        }

        require(totalAmountRequested == lidoWithdrawalQueueAmount, "LidoARM: missing requests");

        emit RegisterLidoWithdrawalRequests(requestIds, totalAmountRequested);
    }

    /**
     * @notice Request a stETH for ETH withdrawal.
     * Reference: https://docs.lido.fi/contracts/withdrawal-queue-erc721/
     * Note: There is a 1k amount limit. Caller should split large withdrawals in chunks of less or equal to 1k each.)
     */
    function requestLidoWithdrawals(uint256[] calldata amounts)
        external
        returns (uint256[] memory requestIds)
    {
        require(msg.sender == owner || msg.sender == operator, "LidoARM: not operator or owner");
        
        requestIds = requestWithdrawals(amounts, address(this));

        // Sum the total amount of stETH being withdraw
        uint256 totalAmountRequested = 0;
        for (uint256 i = 0; i < amounts.length; i++) {
            totalAmountRequested += amounts[i];

            // Store the amount of each withdrawal request
            lidoWithdrawalRequests[requestIds[i]] = amounts[i];
        }

        // Increase the Ether outstanding from the Lido Withdrawal Queue
        lidoWithdrawalQueueAmount += totalAmountRequested;

        emit RequestLidoWithdrawals(amounts, requestIds);
    }

    /**
     * @notice Claim the ETH owed from the redemption requests and convert it to WETH.
     * Before calling this method, caller should check on the request NFTs to ensure the withdrawal was processed.
     * Withdrawal NFTs that have been transferred in from another account will be reverted.
     * @param requestIds The request IDs of the withdrawal requests.
     * @param hintIds The hint IDs of the withdrawal requests.
     * Call `findCheckpointHints` on the Lido withdrawal queue contract to get the hint IDs.
     */
    function claimLidoWithdrawals(uint256[] calldata requestIds, uint256[] calldata hintIds) external {
        // Claim the NFTs for ETH.
        claimWithdrawals(requestIds, hintIds);

        // Reduce the amount outstanding from the Lido Withdrawal Queue.
        // The amount of ETH claimed from the Lido Withdrawal Queue can be less than the requested amount
        // in the event of a mass slashing event of Lido validators.
        uint256 totalAmountRequested = 0;
        for (uint256 i = 0; i < requestIds.length; i++) {
            // Read the requested amount from storage
            uint256 requestAmount = lidoWithdrawalRequests[requestIds[i]];

            // Validate the request came from this Lido ARM contract and not
            // transferred in from another account.
            require(requestAmount > 0, "LidoARM: invalid request");

            totalAmountRequested += requestAmount;
        }

        // Store the reduced outstanding withdrawals from the Lido Withdrawal Queue
        // Since withdrawal NFTs that have been transferred in from another account are reverted above,
        // this subtraction should never underflow.
        lidoWithdrawalQueueAmount -= totalAmountRequested;

        emit ClaimLidoWithdrawals(requestIds);
    }

    /**
     * @dev Calculates the amount of WETH expected to be returned from the Lido Withdrawal Queue.
     * The actual amount returned can be less in the event of a slashing.
     */
    function _externalWithdrawQueue() internal view returns (uint256) {
        return lidoWithdrawalQueueAmount;
    }

    // Placeholder functions for Lido Withdrawal Queue interactions
    // These would need to be implemented with actual Solana program calls
    function getWithdrawalRequests(address owner) internal view returns (uint256[] memory) {
        return new uint256[](0);
    }

    function getWithdrawalStatus(uint256[] memory requestIds) internal view returns (WithdrawalRequestStatus[] memory) {
        return new WithdrawalRequestStatus[](requestIds.length);
    }

    function requestWithdrawals(uint256[] memory amounts, address owner) internal returns (uint256[] memory) {
        return new uint256[](amounts.length);
    }

    function claimWithdrawals(uint256[] memory requestIds, uint256[] memory hintIds) internal {
        // Implementation would call the Lido Withdrawal Queue program
    }

    struct WithdrawalRequestStatus {
        uint256 amountOfStETH;
        uint256 amountOfShares;
        address owner;
        uint256 timestamp;
        bool isClaimed;
        bool isFinalized;
    }
}