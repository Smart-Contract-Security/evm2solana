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
        // On Solana, cross-program calls for token receiver callbacks are not
        // directly equivalent to EVM's code-length checks and try/catch semantics.
        // This is provided as a no-op stub so that contracts importing this
        // library compile under Solang for Solana.
    }
}