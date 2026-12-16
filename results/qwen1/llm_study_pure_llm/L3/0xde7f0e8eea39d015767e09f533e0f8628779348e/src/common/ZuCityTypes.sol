// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.29;

interface IReceiptValidator {
    function validate(address buyer, address recipient, uint64 listingId, uint8 year, uint16 startDay, uint8 daysCount) external returns (bool);
}

enum ReceiptStatus {
    Pending,
    Accepted,
    Canceled,
    Fulfilled
}

enum ItemType {
    Ticket,
    Membership,
    Sponsorship,
    Art,
    Merch,
    Service,
    Room,
    Suite,
    Villa,
    Venue,
    Equipment
}

struct ManagerConfig {
    IReceiptValidator receiptValidator;
}

struct Item {
    uint128 minUnitPrice;
    ItemType itemType;
    bool transferable;
    bool unlimited;
    address token;
    address manager;
}

struct ItemDisplayData {
    uint64 id;
    uint128 minUnitPrice;
    ItemType itemType;
    bool transferable;
    bool unlimited;
    address token;
    address manager;
    address receiptValidator;
    uint256[] reservations;
    bytes32[] segments;
}

struct Receipt {
    uint64 listingId;
    ReceiptStatus status;
    uint8 year;
    uint16 startDay;
    uint8 daysCount;
    uint128 totalPaid;
    address recipient;
    uint128 referrerFee;
    address token;
}

struct ReceiptDisplayData {
    uint64 listingId;
    ReceiptStatus status;
    uint8 year;
    uint16 startDay;
    uint8 daysCount;
    uint128 totalPaid;
    address recipient;
    uint128 referrerFee;
    address token;
    uint256 receiptId;
}

struct ReceiptMasks {
    bytes32 k1;
    uint256 m1;
    bytes32 k2;
    uint256 m2;
}

struct ReceiptDates {
    uint64 listingId;
    uint8 year;
    uint16 startDay;
    uint8 daysCount;
}

struct DiscountParams {
    uint256 totalPrice;
    uint8 itemCount;
    uint16 totalQuantity;
    address buyer;
}

error InsufficientPayment();
error InvalidGuest();
error InvalidItemManager();
error InvalidBanDeadline();
error InvalidReceiptLength();
error InvalidReceiptDate();
error ReceiptAlreadyConfirmedOrCanceled();
error ReceiptAlreadyFinalized();
error ReceiptNotTransferable();
error ItemNotTransferable();
error InvalidBulkPayment();
error ItemNeedsPrice();
error ItemAlreadyReserved();
error ReferrerFeeTooHigh();
error CancelFeeTooHigh();
error RecipientBan();
error ManagerBanned();
error MixedManagers();
error MixedPaymentTokens();
error InvalidToken();
error ReceiptNotReceiptValidatored();
error CallerNotReceiptValidatored();
error YearOutOfRange();