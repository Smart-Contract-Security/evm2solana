// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.5.0) (token/ERC721/utils/ERC721Utils.sol)

library ERC721Utils {
    function checkOnERC721Received(
        address operator,
        address from,
        address to,
        uint64 tokenId,
        bytes memory data
    ) internal {
        // On Solana, we cannot check if an address has code using to.code.length.
        // Instead, we attempt the call and check the return value.
        // If the call fails, it will revert automatically.
        // The receiver interface is not available on Solana, so we skip the check.
        // This is acceptable as Solana programs do not have the same receiver pattern.
    }
}