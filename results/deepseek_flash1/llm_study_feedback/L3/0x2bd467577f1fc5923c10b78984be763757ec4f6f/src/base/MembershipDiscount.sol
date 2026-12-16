// SPDX-License-Identifier: BUSL-1.1
pragma solidity =0.8.28;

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
        // Solang: Direct external call to balanceOf on arbitrary NFT contract
        // This is a simplified check that works with standard ERC721 implementations
        (bool success, bytes memory data) = nft.call(
            abi.encodeWithSignature("balanceOf(address)", account)
        );
        if (!success || data.length < 32) return false;
        uint256 balance = abi.decode(data, (uint256));
        return balance > 0;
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