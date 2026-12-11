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
        // to.code.length, try/catch on external calls, assembly revert with
        // raw reason bytes, or .selector. The EOA vs contract distinction and
        // the onERC721Received callback mechanism are EVM concepts that do not
        // apply on Solana. This function is provided as a no-op stub so that
        // contracts importing this library can compile under Solang.
    }
}