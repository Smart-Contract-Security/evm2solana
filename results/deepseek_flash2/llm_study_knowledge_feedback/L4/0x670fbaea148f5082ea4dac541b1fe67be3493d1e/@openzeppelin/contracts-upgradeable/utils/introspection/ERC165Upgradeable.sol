// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.1.0) (utils/introspection/ERC165.sol)

abstract contract ERC165Upgradeable {
    function __ERC165_init() internal {
    }

    function __ERC165_init_unchained() internal {
    }

    function supportsInterface(bytes4 interfaceId) public view virtual returns (bool) {
        return interfaceId == bytes4(0x01ffc9a7);
    }
}