// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.29;

struct Receipt {
    address buyer;
    uint256 totalQuantity;
    uint256 itemCount;
    uint256 totalPrice;
}

struct DiscountParams {
    address buyer;
    uint256 totalQuantity;
    uint256 itemCount;
    uint256 totalPrice;
}

interface IReceiptValidator {
    function validateBuyer(address buyer) external view returns (bool);
    function validateReceipt(Receipt memory b) external view returns (bool);
    function discount(DiscountParams calldata discountData) external view returns (uint256);
}

struct CommunityCriteria {
    address tokenAddress;
    uint256 minBalance;
}

@program_id("RcptVdr111111111111111111111111111111111111")
contract Ownable {
    @account(readable, signer)
    address public owner;

    modifier onlyOwner() {
        require(tx.accounts.owner.is_signer, "Unauthorized");
        require(tx.accounts.owner.key == owner, "Unauthorized");
        _;
    }

    function _initializeOwner(address newOwner) internal {
        owner = newOwner;
    }
}

library SafeTransferLib {
    function safeTransferAllETH(@mutableAccount payer, @mutableAccount to) internal {
        uint64 amount = tx.accounts.payer.lamports;
        if (amount > 0) {
            tx.accounts.payer.lamports -= amount;
            tx.accounts.to.lamports += amount;
        }
    }
}

@program_id("RcptVdr222222222222222222222222222222222222")
contract ReceiptValidator is IReceiptValidator, Ownable {
    uint256 private constant MAX_COMMUNITY_TOKENS = 20;

    uint16 internal constant BPS_DENOM = 100_00;
    uint16 internal constant MAX_DISCOUNT = 70_00;

    address[] private communityTokensList;
    mapping(address => bool) private communityTokensSet;

    mapping(address => uint256) public communityMinBalance;

    uint16 public perQuantityDiscountRateBps = 1_00;
    uint16 public perCommunityDiscountRateBps = 3_00;
    uint16 public perBulkItemDiscountRateBps = 5_00;

    uint16 public maxCommunityDiscountBps = 15_00;
    uint16 public maxQuantityDiscountBps = 40_00;
    uint16 public maxBulkDiscountBps = 15_00;

    bool private _initialized;

    event CommunityUpdated(address indexed token, uint256 minBalance);
    event CommunityRemoved(address indexed token);

    constructor(@account(readable, signer) address admin) {
        _initializeOwner(admin);
    }

    function initialize(CommunityCriteria[] calldata _communities) external onlyOwner {
        require(!_initialized, "AlreadyInitialized");
        _initialized = true;

        for (uint256 i = 0; i < _communities.length; ) {
            _setCommunity(_communities[i].tokenAddress, _communities[i].minBalance);
            unchecked {
                ++i;
            }
        }
    }

    function validateBuyer(address buyer) public view virtual returns (bool) {
        if (buyer == address(0)) return false;
        uint256 len = communityTokensList.length;
        if (len == 0) return false;

        return false;
    }

    function validateReceipt(Receipt memory b) public view virtual returns (bool) {
        return true;
    }

    function discount(DiscountParams calldata discountData) external view returns (uint256) {
        uint256 discountedTotal = discountData.totalPrice;
        uint256[] memory discountRates = getDiscountsAvailable(discountData);
        for (uint256 i = 0; i < discountRates.length; ) {
            discountedTotal = (discountedTotal * discountRates[i]) / BPS_DENOM;
            unchecked {
                ++i;
            }
        }

        return discountedTotal;
    }

    function personalDiscountRate(address buyer) public view virtual returns (uint256) {
        if (buyer == address(0)) return BPS_DENOM;
        uint256 totalDiscount = 0;
        uint256 len = communityTokensList.length;

        return BPS_DENOM - (totalDiscount > maxCommunityDiscountBps ? maxCommunityDiscountBps : totalDiscount);
    }

    function quantityDiscountRate(uint256 totalQuantity) public view virtual returns (uint256) {
        uint256 qtyDiscount = totalQuantity * perQuantityDiscountRateBps;
        return BPS_DENOM - (qtyDiscount > maxQuantityDiscountBps ? maxQuantityDiscountBps : qtyDiscount);
    }

    function bulkDiscountRate(uint256 itemCount) public view returns (uint256) {
        if (itemCount > 1) {
            uint256 bulkDiscount = itemCount * perBulkItemDiscountRateBps;
            return BPS_DENOM - (bulkDiscount > maxBulkDiscountBps ? maxBulkDiscountBps : bulkDiscount);
        }
        return BPS_DENOM;
    }

    function getDiscountsAvailable(DiscountParams calldata discountData)
        public
        view
        virtual
        returns (uint256[] memory discounts)
    {
        discounts = new uint256[](3);
        discounts[0] = personalDiscountRate(discountData.buyer);
        discounts[1] = quantityDiscountRate(discountData.totalQuantity);
        discounts[2] = bulkDiscountRate(discountData.itemCount);
    }

    function updateCommunity(CommunityCriteria calldata criteria) external onlyOwner {
        require(criteria.tokenAddress != address(0), "InvalidCommunity");

        if (criteria.minBalance == 0) {
            if (communityTokensSet[criteria.tokenAddress]) {
                _removeCommunity(criteria.tokenAddress);
                delete communityMinBalance[criteria.tokenAddress];
                emit CommunityRemoved(criteria.tokenAddress);
            }
        } else {
            _setCommunity(criteria.tokenAddress, criteria.minBalance);
        }
    }

    function _removeCommunity(address token) internal {
        uint256 len = communityTokensList.length;
        for (uint256 i = 0; i < len; i++) {
            if (communityTokensList[i] == token) {
                communityTokensList[i] = communityTokensList[len - 1];
                communityTokensList.pop();
                communityTokensSet[token] = false;
                break;
            }
        }
    }

    function _setCommunity(address token, uint256 minBalance) internal {
        require(token != address(0), "InvalidCommunity");
        require(minBalance != 0, "InvalidCommunity");
        require(communityTokensSet[token] || communityTokensList.length < MAX_COMMUNITY_TOKENS, "MaxCommunitiesExceeded");

        if (!communityTokensSet[token]) {
            communityTokensList.push(token);
            communityTokensSet[token] = true;
        }
        communityMinBalance[token] = minBalance;

        emit CommunityUpdated(token, minBalance);
    }

    function communitiesCount() external view returns (uint256) {
        return communityTokensList.length;
    }

    function allCommunities() external view returns (CommunityCriteria[] memory) {
        uint256 len = communityTokensList.length;
        CommunityCriteria[] memory result = new CommunityCriteria[](len);

        for (uint256 i = 0; i < len; ) {
            address token = communityTokensList[i];
            result[i] = CommunityCriteria({tokenAddress: token, minBalance: communityMinBalance[token]});
            unchecked {
                ++i;
            }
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

    function rescueETH(@mutableAccount payer, @mutableAccount to) external onlyOwner {
        SafeTransferLib.safeTransferAllETH(payer, to);
    }

    function _assertMaxDiscounts() internal view {
        require(maxCommunityDiscountBps + maxQuantityDiscountBps + maxBulkDiscountBps <= MAX_DISCOUNT, "MaxDiscountExceeded");
    }
}