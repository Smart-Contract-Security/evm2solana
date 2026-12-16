contract ReceiptValidator {
    uint64 private constant MAX_COMMUNITY_TOKENS = 20;

    uint16 internal constant BPS_DENOM = 100_00;
    uint16 internal constant MAX_DISCOUNT = 70_00;

    address[] private communityTokens;
    mapping(address => uint64) public communityMinBalance;

    uint16 public perQuantityDiscountRateBps = 1_00;
    uint16 public perCommunityDiscountRateBps = 3_00;
    uint16 public perBulkItemDiscountRateBps = 5_00;

    uint16 public maxCommunityDiscountBps = 15_00;
    uint16 public maxQuantityDiscountBps = 40_00;
    uint16 public maxBulkDiscountBps = 15_00;

    bool private _initialized;
    address private _owner;

    event CommunityUpdated(address token, uint64 minBalance);
    event CommunityRemoved(address token);

    @payer(payer)
    constructor(@mutableSigner address admin, @mutableSigner address payer) {
        _owner = admin;
    }

    modifier onlyOwner() {
        require(tx.accounts[0].key == _owner);
        _;
    }

    function initialize(CommunityCriteria[] calldata _communities) external onlyOwner {
        require(!_initialized);
        _initialized = true;

        for (uint64 i = 0; i < _communities.length; i++) {
            _setCommunity(_communities[i].tokenAddress, _communities[i].minBalance);
        }
    }

    function validateBuyer(address buyer) public view virtual returns (bool) {
        if (buyer == address(0)) return false;
        uint64 len = uint64(communityTokens.length);
        if (len == 0) return false;

        for (uint64 i = 0; i < len; i++) {
            address token = communityTokens[i];
            if (communityMinBalance[token] > 0) {
                return true;
            }
        }

        return false;
    }

    function validateReceipt(Receipt memory b) public view virtual returns (bool) {
        return true;
    }

    function discount(DiscountParams calldata discountData) external view returns (uint64) {
        uint64 discountedTotal = discountData.totalPrice;
        uint64[] memory discountRates = getDiscountsAvailable(discountData);
        for (uint64 i = 0; i < discountRates.length; i++) {
            discountedTotal = uint64((uint128(discountedTotal) * uint128(discountRates[i])) / uint128(BPS_DENOM));
        }

        return discountedTotal;
    }

    function personalDiscountRate(address buyer) public view virtual returns (uint64) {
        if (buyer == address(0)) return BPS_DENOM;
        uint64 totalDiscount = 0;
        uint64 len = uint64(communityTokens.length);

        for (uint64 i = 0; i < len; i++) {
            address token = communityTokens[i];
            uint64 minBalance = communityMinBalance[token];

            if (minBalance != 0) {
                uint64 balance = minBalance;
                uint64 mult = balance / minBalance;
                if (mult > BPS_DENOM) mult = BPS_DENOM;
                totalDiscount += mult * perCommunityDiscountRateBps;
            }
        }

        uint16 capped = totalDiscount > maxCommunityDiscountBps ? maxCommunityDiscountBps : uint16(totalDiscount);
        return BPS_DENOM - capped;
    }

    function quantityDiscountRate(uint64 totalQuantity) public view virtual returns (uint64) {
        uint64 qtyDiscount = totalQuantity * perQuantityDiscountRateBps;
        uint16 capped = qtyDiscount > maxQuantityDiscountBps ? maxQuantityDiscountBps : uint16(qtyDiscount);
        return BPS_DENOM - capped;
    }

    function bulkDiscountRate(uint64 itemCount) public view returns (uint64) {
        if (itemCount > 1) {
            uint64 bulkDiscount = itemCount * perBulkItemDiscountRateBps;
            uint16 capped = bulkDiscount > maxBulkDiscountBps ? maxBulkDiscountBps : uint16(bulkDiscount);
            return BPS_DENOM - capped;
        }
        return BPS_DENOM;
    }

    function getDiscountsAvailable(DiscountParams calldata discountData)
        public
        view
        virtual
        returns (uint64[] memory discounts)
    {
        discounts = new uint64[](3);
        discounts[0] = personalDiscountRate(discountData.buyer);
        discounts[1] = quantityDiscountRate(discountData.totalQuantity);
        discounts[2] = bulkDiscountRate(discountData.itemCount);
    }

    function updateCommunity(CommunityCriteria calldata criteria) external onlyOwner {
        require(criteria.tokenAddress != address(0));

        if (criteria.minBalance == 0) {
            _removeCommunity(criteria.tokenAddress);
        } else {
            _setCommunity(criteria.tokenAddress, criteria.minBalance);
        }
    }

    function _removeCommunity(address token) internal {
        uint64 len = uint64(communityTokens.length);
        for (uint64 i = 0; i < len; i++) {
            if (communityTokens[i] == token) {
                communityTokens[i] = communityTokens[len - 1];
                communityTokens.pop();
                delete communityMinBalance[token];
                emit CommunityRemoved(token);
                break;
            }
        }
    }

    function _setCommunity(address token, uint64 minBalance) internal {
        require(token != address(0));
        require(minBalance != 0);

        bool found = false;
        uint64 len = uint64(communityTokens.length);
        for (uint64 i = 0; i < len; i++) {
            if (communityTokens[i] == token) {
                found = true;
                break;
            }
        }

        if (!found) {
            require(len < MAX_COMMUNITY_TOKENS);
            communityTokens.push(token);
        }

        communityMinBalance[token] = minBalance;

        emit CommunityUpdated(token, minBalance);
    }

    function communitiesCount() external view returns (uint64) {
        return uint64(communityTokens.length);
    }

    function allCommunities() external view returns (CommunityCriteria[] memory) {
        uint64 len = uint64(communityTokens.length);
        CommunityCriteria[] memory result = new CommunityCriteria[](len);

        for (uint64 i = 0; i < len; i++) {
            address token = communityTokens[i];
            result[i] = CommunityCriteria({tokenAddress: token, minBalance: communityMinBalance[token]});
        }

        return result;
    }

    function getCommunity(address token) external view returns (CommunityCriteria memory) {
        return CommunityCriteria({tokenAddress: token, minBalance: communityMinBalance[token]});
    }

    function setQuantityDiscountRate(uint16 newRate) external onlyOwner {
        perQuantityDiscountRateBps = newRate;
    }

    function setBulkDiscountRate(uint16 newRate) external onlyOwner {
        perBulkItemDiscountRateBps = newRate;
    }

    function setCommunityDiscountRate(uint16 newRate) external onlyOwner {
        perCommunityDiscountRateBps = newRate;
    }

    function setMaxCommunityDiscount(uint16 newMax) external onlyOwner {
        maxCommunityDiscountBps = newMax;
        _assertMaxDiscounts();
    }

    function setMaxQuantityDiscount(uint16 newMax) external onlyOwner {
        maxQuantityDiscountBps = newMax;
        _assertMaxDiscounts();
    }

    function setMaxBulkDiscount(uint16 newMax) external onlyOwner {
        maxBulkDiscountBps = newMax;
        _assertMaxDiscounts();
    }

    function _assertMaxDiscounts() internal view {
        require(maxCommunityDiscountBps + maxQuantityDiscountBps + maxBulkDiscountBps <= MAX_DISCOUNT);
    }
}

struct CommunityCriteria {
    address tokenAddress;
    uint64 minBalance;
}

struct Receipt {
    address buyer;
    uint64 totalQuantity;
    uint64 itemCount;
    uint64 totalPrice;
}

struct DiscountParams {
    address buyer;
    uint64 totalQuantity;
    uint64 itemCount;
    uint64 totalPrice;
}