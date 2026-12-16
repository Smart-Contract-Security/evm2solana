interface IERC721 {
    function balanceOf(address owner) external view returns (uint64 balance);
    function ownerOf(uint64 tokenId) external view returns (address owner);
    function safeTransferFrom(address from, address to, uint64 tokenId, bytes calldata data) external;
    function safeTransferFrom(address from, address to, uint64 tokenId) external;
    function transferFrom(address from, address to, uint64 tokenId) external;
    function approve(address to, uint64 tokenId) external;
    function setApprovalForAll(address operator, bool approved) external;
    function getApproved(uint64 tokenId) external view returns (address operator);
    function isApprovedForAll(address owner, address operator) external view returns (bool);
}

interface IERC721Metadata is IERC721 {
    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function tokenURI(uint64 tokenId) external view returns (string memory);
}