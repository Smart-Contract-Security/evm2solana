// SPDX-License-Identifier: MIT
// ERC721A Contracts v4.3.0
// Creator: Chiru Labs

struct TokenOwnership {
    address addr;
    uint64 startTimestamp;
    bool burned;
    uint24 extraData;
}

interface IERC721AQueryable {
    function explicitOwnershipOf(uint64 tokenId) external view returns (TokenOwnership memory);

    function explicitOwnershipsOf(uint64[] memory tokenIds) external view returns (TokenOwnership[] memory);

    function tokensOfOwnerIn(
        address owner,
        uint64 start,
        uint64 stop
    ) external view returns (uint64[] memory);

    function tokensOfOwner(address owner) external view returns (uint64[] memory);
}