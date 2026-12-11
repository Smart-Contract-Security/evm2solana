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
        // On Solana via Solang, cross-program calls and code size checks
        // are not directly equivalent to EVM behavior. The try/catch with
        // .code.length and assembly revert patterns are not supported.
        // This function is provided as a no-op stub for compilation purposes.
    }
}