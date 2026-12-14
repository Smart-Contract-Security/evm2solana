// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.1.0) (token/ERC721/IERC721Receiver.sol)

interface IERC721Receiver {
    function onERC721Received(
        address operator,
        address from,
        uint64 tokenId,
        bytes calldata data
    ) external returns (bytes4);
}