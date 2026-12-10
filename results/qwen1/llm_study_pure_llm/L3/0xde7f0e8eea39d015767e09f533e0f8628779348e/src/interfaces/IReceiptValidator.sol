pragma solidity ^0.8.29;
import {Receipt, DiscountParams} from "../common/ZuCityTypes.sol";

interface IReceiptValidator {
    function validateBuyer(address buyer) external returns (bool);
    function validateReceipt(Receipt memory b) external returns (bool);
    function discount(DiscountParams memory discountData) external returns (uint256);
    function getDiscountsAvailable(DiscountParams memory discountData) external returns (uint256[] memory);
}