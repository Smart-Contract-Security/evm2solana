contract MembershipDiscount {
    uint64 internal constant MAX_DISCOUNT_BPS = 10_000;

    bytes32 public constant ACTION_SET_NFT_COLLECTION = keccak256("SET_NFT_COLLECTION");

    address public nftCollection;

    event NftCollectionChanged(address oldCollection, address newCollection);

    function _isMember(
        address account
    ) internal view returns (bool) {
        address nft = nftCollection;
        if (nft == address(0)) return false;
        // SPL Token membership check would be performed here on Solana.
        // ERC-721 interface is not compatible with Solana.
        return false;
    }

    function _effectiveCost(
        uint64 baseCost,
        uint64 discountBps,
        address account
    ) internal view returns (uint64) {
        if (baseCost == 0 || discountBps == 0 || !_isMember(account)) return baseCost;
        return baseCost - uint64(uint128(baseCost) * uint128(discountBps) / uint128(MAX_DISCOUNT_BPS));
    }

    function _setNftCollection(
        address _nft
    ) internal {
        emit NftCollectionChanged(nftCollection, _nft);
        nftCollection = _nft;
    }
}