struct Receipt {
    address buyer;
    uint256 amount;
}

struct DiscountParams {
    uint256 baseAmount;
    uint256 discountRate;
}

interface IReceiptValidator {
    function validateBuyer(address buyer) external view returns (bool);
    function validateReceipt(Receipt memory b) external view returns (bool);
    function discount(DiscountParams memory discountData) external view returns (uint256);
    function getDiscountsAvailable(DiscountParams memory discountData) external view returns (uint256[] memory);
}