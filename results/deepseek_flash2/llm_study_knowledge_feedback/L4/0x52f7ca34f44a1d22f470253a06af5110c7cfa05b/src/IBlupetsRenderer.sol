// SPDX-License-Identifier: MIT
pragma solidity ^0.8.17;

interface IBlupetsRenderer {
    function tokenURI(uint64 tokenId) external view returns (string memory);
}