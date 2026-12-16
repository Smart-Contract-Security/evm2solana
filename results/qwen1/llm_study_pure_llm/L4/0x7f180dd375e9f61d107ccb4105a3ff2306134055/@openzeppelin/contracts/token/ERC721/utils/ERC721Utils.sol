// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

library ERC721Utils {
    function checkOnERC721Received(
        address operator,
        address from,
        address to,
        uint256 tokenId,
        bytes memory data
    ) internal pure {
        // On Solana, EVM-style receiver callbacks (onERC721Received) are not applicable.
        // This function is provided as a no-op stub for Solang compatibility.
    }
}