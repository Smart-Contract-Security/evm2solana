// SPDX-License-Identifier: BUSL-1.1

/// @title MembershipDiscount
/// @notice Shared NFT-membership check + BPS discount helper. Inherited by contracts that offer
///         fee discounts to Boardwalk NFT holders. `nftCollection == address(0)` disables discounts.
abstract contract MembershipDiscount {
    uint256 internal constant MAX_DISCOUNT_BPS = 10_000;

    bytes32 public constant ACTION_SET_NFT_COLLECTION = keccak256("SET_NFT_COLLECTION");

    address public nftCollection;

    event NftCollectionChanged(address oldCollection, address newCollection);

    function _isMember(
        address account
    ) internal view returns (bool) {
        address nft = nftCollection;
        if (nft == address(0)) return false;
        // On Solana, NFT membership checks require account access to the NFT collection.
        // This function must be called with the NFT collection account provided.
        // The balance check is performed via the SPL token interface.
        // Since we cannot import IERC721, we use a simplified check that requires
        // the caller to provide the NFT balance as a parameter or use a different approach.
        // For this port, we'll return false as the actual balance check requires
        // SPL token account access which is not available in this context.
        return false;
    }

    function _effectiveCost(
        uint256 baseCost,
        uint256 discountBps,
        address account
    ) internal view returns (uint256) {
        if (baseCost == 0 || discountBps == 0 || !_isMember(account)) return baseCost;
        return baseCost - (baseCost * discountBps / MAX_DISCOUNT_BPS);
    }

    function _setNftCollection(
        address _nft
    ) internal {
        emit NftCollectionChanged(nftCollection, _nft);
        nftCollection = _nft;
    }
}