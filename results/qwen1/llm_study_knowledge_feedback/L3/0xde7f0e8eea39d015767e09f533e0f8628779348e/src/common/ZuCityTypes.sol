// SPDX-License-Identifier: BUSL-1.1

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
    address receiptValidator;
}

struct Item {
    uint64 minUnitPrice;
    ItemType itemType;
    bool transferable;
    bool unlimited;
    address token;
    address manager;
}

struct ItemDisplayData {
    uint64 id;
    uint64 minUnitPrice;
    ItemType itemType;
    bool transferable;
    bool unlimited;
    address token;
    address manager;
    address receiptValidator;
    uint64[] reservations;
    bytes32[] segments;
}

struct Receipt {
    uint64 listingId;
    ReceiptStatus status;
    uint8 year;
    uint16 startDay;
    uint8 daysCount;
    uint64 totalPaid;
    address recipient;
    uint64 referrerFee;
    address token;
}

struct ReceiptDisplayData {
    uint64 listingId;
    ReceiptStatus status;
    uint8 year;
    uint16 startDay;
    uint8 daysCount;
    uint64 totalPaid;
    address recipient;
    uint64 referrerFee;
    address token;
    uint64 receiptId;
}

struct ReceiptMasks {
    bytes32 k1;
    uint64 m1;
    bytes32 k2;
    uint64 m2;
}

struct ReceiptDates {
    uint64 listingId;
    uint8 year;
    uint16 startDay;
    uint8 daysCount;
}

struct DiscountParams {
    uint64 totalPrice;
    uint8 itemCount;
    uint16 totalQuantity;
    address buyer;
}