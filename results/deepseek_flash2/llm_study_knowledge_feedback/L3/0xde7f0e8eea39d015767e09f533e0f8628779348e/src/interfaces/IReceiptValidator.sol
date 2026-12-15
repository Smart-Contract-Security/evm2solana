pragma solidity ^0.8.29;

struct Receipt {
    address buyer;
    uint256 amount;
    uint256 timestamp;
    bytes32 receiptId;
}

struct DiscountParams {
    address buyer;
    uint256 amount;
    uint256 timestamp;
    bytes32 receiptId;
    uint256[] discountIds;
}

interface IReceiptValidator {
    function validateBuyer(address buyer) external view returns (bool);
    function validateReceipt(Receipt memory b) external view returns (bool);
    function discount(DiscountParams memory discountData) external view returns (uint256);
    function getDiscountsAvailable(DiscountParams memory discountData) external view returns (uint256[] memory);
}