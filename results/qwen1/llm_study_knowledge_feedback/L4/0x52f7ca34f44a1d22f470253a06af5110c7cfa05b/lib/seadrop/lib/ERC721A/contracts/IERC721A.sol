// SPDX-License-Identifier: MIT
// ERC721A Contracts v4.2.2
// Creator: Chiru Labs

@program_id("ERC721A1111111111111111111111111111111111111")
interface IERC721A {
    struct TokenOwnership {
        address addr;
        uint64 startTimestamp;
        bool burned;
        uint32 extraData;
    }

    function totalSupply() external view returns (uint64);

    function supportsInterface(bytes4 interfaceId) external view returns (bool);

    event Transfer(address from, address to, uint64 tokenId);

    event Approval(address owner, address approved, uint64 tokenId);

    event ApprovalForAll(address owner, address operator, bool approved);

    @account(readable)
    function balanceOf(address owner) external view returns (uint64 balance);

    function ownerOf(uint64 tokenId) external view returns (address owner);

    @account(signer, writable)
    @account(writable)
    function safeTransferFrom(
        address from,
        address to,
        uint64 tokenId,
        bytes calldata data
    ) external;

    @account(signer, writable)
    @account(writable)
    function safeTransferFrom(
        address from,
        address to,
        uint64 tokenId
    ) external;

    @account(signer, writable)
    @account(writable)
    function transferFrom(
        address from,
        address to,
        uint64 tokenId
    ) external;

    @account(signer)
    function approve(address to, uint64 tokenId) external;

    @account(signer)
    function setApprovalForAll(address operator, bool _approved) external;

    function getApproved(uint64 tokenId) external view returns (address operator);

    function isApprovedForAll(address owner, address operator) external view returns (bool);

    function name() external view returns (string memory);

    function symbol() external view returns (string memory);

    function tokenURI(uint64 tokenId) external view returns (string memory);

    event ConsecutiveTransfer(uint64 fromTokenId, uint64 toTokenId, address from, address to);
}