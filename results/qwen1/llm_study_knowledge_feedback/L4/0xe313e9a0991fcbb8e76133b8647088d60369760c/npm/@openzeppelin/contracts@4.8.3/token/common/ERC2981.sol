contract ERC2981 {
    struct RoyaltyInfo {
        address receiver;
        uint64 royaltyFraction;
    }

    RoyaltyInfo private _defaultRoyaltyInfo;
    mapping(uint64 => RoyaltyInfo) private _tokenRoyaltyInfo;

    function supportsInterface(bytes4 interfaceId) public view virtual returns (bool) {
        return interfaceId == bytes4(0x2a55205a);
    }

    function royaltyInfo(uint64 _tokenId, uint64 _salePrice) public view virtual returns (address, uint64) {
        RoyaltyInfo memory royalty = _tokenRoyaltyInfo[_tokenId];

        if (royalty.receiver == address(0)) {
            royalty = _defaultRoyaltyInfo;
        }

        uint64 royaltyAmount = (_salePrice * royalty.royaltyFraction) / _feeDenominator();

        return (royalty.receiver, royaltyAmount);
    }

    function _feeDenominator() internal pure virtual returns (uint64) {
        return 10000;
    }

    function _setDefaultRoyalty(address receiver, uint64 feeNumerator) internal virtual {
        require(feeNumerator <= _feeDenominator());
        require(receiver != address(0));

        _defaultRoyaltyInfo = RoyaltyInfo(receiver, feeNumerator);
    }

    function _deleteDefaultRoyalty() internal virtual {
        delete _defaultRoyaltyInfo;
    }

    function _setTokenRoyalty(
        uint64 tokenId,
        address receiver,
        uint64 feeNumerator
    ) internal virtual {
        require(feeNumerator <= _feeDenominator());
        require(receiver != address(0));

        _tokenRoyaltyInfo[tokenId] = RoyaltyInfo(receiver, feeNumerator);
    }

    function _resetTokenRoyalty(uint64 tokenId) internal virtual {
        delete _tokenRoyaltyInfo[tokenId];
    }
}