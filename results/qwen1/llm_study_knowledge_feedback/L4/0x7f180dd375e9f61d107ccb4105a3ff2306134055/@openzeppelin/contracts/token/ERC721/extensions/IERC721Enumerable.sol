interface IERC721 {
    function balanceOf(address owner) external view returns (uint64);
    function ownerOf(uint64 tokenId) external view returns (address);
    function safeTransferFrom(address from, address to, uint64 tokenId) external;
    function transferFrom(address from, address to, uint64 tokenId) external;
    function approve(address to, uint64 tokenId) external;
    function setApprovalForAll(address operator, bool approved) external;
    function getApproved(uint64 tokenId) external view returns (address);
    function isApprovedForAll(address owner, address operator) external view returns (bool);
}

interface IERC721Enumerable is IERC721 {
    function totalSupply() external view returns (uint64);
    function tokenOfOwnerByIndex(address owner, uint64 index) external view returns (uint64);
    function tokenByIndex(uint64 index) external view returns (uint64);
}