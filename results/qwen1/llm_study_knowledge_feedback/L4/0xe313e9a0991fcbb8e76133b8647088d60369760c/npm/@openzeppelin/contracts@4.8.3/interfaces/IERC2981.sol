interface IERC165 {
    function supportsInterface(bytes4 interfaceId) external view returns (bool);
}

@program_id("11111111111111111111111111111112")
interface IERC2981 is IERC165 {
    function royaltyInfo(uint64 tokenId, uint64 salePrice)
        external
        view
        returns (address receiver, uint64 royaltyAmount);
}