// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

type Currency is address;
type PoolId is bytes32;

struct PoolKey {
    Currency currency0;
    Currency currency1;
    uint24 fee;
    int24 tickSpacing;
    address hooks;
}

error ProtocolFeeTooLarge(uint24 fee);
error InvalidCaller();
error ProtocolFeeCurrencySynced();

event ProtocolFeeControllerUpdated(address indexed protocolFeeController);
event ProtocolFeeUpdated(PoolId indexed id, uint24 protocolFee);

@program_id("Protoco1Fees1111111111111111111111111111111")
contract IProtocolFees {
    function protocolFeesAccrued(Currency currency) external view returns (uint256 amount) {
        revert("not implemented");
    }

    function setProtocolFee(PoolKey memory key, uint24 newProtocolFee) external {
        revert("not implemented");
    }

    function setProtocolFeeController(address controller) external {
        revert("not implemented");
    }

    function collectProtocolFees(address recipient, Currency currency, uint256 amount)
        external
        returns (uint256 amountCollected)
    {
        revert("not implemented");
    }

    function protocolFeeController() external view returns (address) {
        revert("not implemented");
    }
}