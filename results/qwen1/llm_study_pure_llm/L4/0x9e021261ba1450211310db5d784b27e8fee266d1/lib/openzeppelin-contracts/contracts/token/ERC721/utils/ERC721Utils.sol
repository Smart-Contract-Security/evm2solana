// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC721Receiver {
    function onERC721Received(
        address operator,
        address from,
        uint256 tokenId,
        bytes calldata data
    ) external returns (bytes4);
}

interface IERC721Errors {
    error ERC721InvalidReceiver(address receiver);
}

library ERC721Utils {
    function checkOnERC721Received(
        address operator,
        address from,
        address to,
        uint256 tokenId,
        bytes memory data
    ) internal {
        // Solang for Solana does not support EVM-specific features such as
        // checking deployed code size, try/catch on external calls, or raw assembly reverts.
        // Cross-program invocation for token receiver callbacks is not directly portable.
        // This function is provided as a no-op stub for Solana compatibility.
    }
}