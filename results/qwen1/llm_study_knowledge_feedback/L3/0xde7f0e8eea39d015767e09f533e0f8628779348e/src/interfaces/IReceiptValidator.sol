import {Receipt, DiscountParams} from "../common/ZuCityTypes.sol";

interface IReceiptValidator {
    @account(readable)
    function validateBuyer(address buyer) external view returns (bool);
    @account(readable)
    function validateReceipt(Receipt memory b) external view returns (bool);
    @account(readable)
    function discount(DiscountParams memory discountData) external view returns (uint64);
    @account(readable)
    function getDiscountsAvailable(DiscountParams memory discountData) external view returns (uint64[] memory);
}