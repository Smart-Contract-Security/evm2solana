// SPDX-License-Identifier: MIT

import "solana";

@program_id("BasicRoyalties11111111111111111111111111111111")
abstract contract ERC2981 {
    address private _defaultRoyaltyReceiver;
    uint96 private _defaultFeeNumerator;

    mapping(uint64 => address) private _tokenRoyaltyReceivers;
    mapping(uint64 => uint96) private _tokenFeeNumerators;

    function _setDefaultRoyalty(address receiver, uint96 feeNumerator) internal virtual {
        _defaultRoyaltyReceiver = receiver;
        _defaultFeeNumerator = feeNumerator;
    }

    function _setTokenRoyalty(uint64 tokenId, address receiver, uint96 feeNumerator) internal virtual {
        _tokenRoyaltyReceivers[tokenId] = receiver;
        _tokenFeeNumerators[tokenId] = feeNumerator;
    }

    function royaltyInfo(uint64 tokenId, uint64 salePrice) public view virtual returns (address, uint64) {
        address receiver = _tokenRoyaltyReceivers[tokenId];
        uint96 feeNumerator = _tokenFeeNumerators[tokenId];
        if (receiver == address(0)) {
            receiver = _defaultRoyaltyReceiver;
            feeNumerator = _defaultFeeNumerator;
        }
        uint64 royaltyAmount = 0;
        if (feeNumerator > 0 && salePrice > 0) {
            royaltyAmount = uint64((uint128(salePrice) * uint128(feeNumerator)) / 10000);
        }
        return (receiver, royaltyAmount);
    }
}

abstract contract BasicRoyaltiesBase is ERC2981 {

    event DefaultRoyaltySet(address receiver, uint96 feeNumerator);
    event TokenRoyaltySet(uint64 tokenId, address receiver, uint96 feeNumerator);

    function _setDefaultRoyalty(address receiver, uint96 feeNumerator) internal virtual override {
        super._setDefaultRoyalty(receiver, feeNumerator);
        emit DefaultRoyaltySet(receiver, feeNumerator);
    }

    function _setTokenRoyalty(uint64 tokenId, address receiver, uint96 feeNumerator) internal virtual override {
        super._setTokenRoyalty(tokenId, receiver, feeNumerator);
        emit TokenRoyaltySet(tokenId, receiver, feeNumerator);
    }
}

abstract contract BasicRoyalties is BasicRoyaltiesBase {
    constructor(address receiver, uint96 feeNumerator) {
        _setDefaultRoyalty(receiver, feeNumerator);
    }
}

abstract contract BasicRoyaltiesInitializable is BasicRoyaltiesBase {}