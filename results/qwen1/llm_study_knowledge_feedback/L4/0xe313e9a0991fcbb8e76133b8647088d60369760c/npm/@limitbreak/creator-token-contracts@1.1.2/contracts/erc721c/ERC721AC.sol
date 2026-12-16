abstract contract ERC721AC {

    constructor(string memory name_, string memory symbol_) {}

    function supportsInterface(bytes4 interfaceId) public view virtual returns (bool) {
        return false;
    }

    function _beforeTokenTransfers(
        address from,
        address to,
        uint64 startTokenId,
        uint64 quantity
    ) internal virtual {
        for (uint64 i = 0; i < quantity;) {
            _validateBeforeTransfer(from, to, startTokenId + i);
            unchecked {
                ++i;
            }
        }
    }

    function _afterTokenTransfers(
        address from,
        address to,
        uint64 startTokenId,
        uint64 quantity
    ) internal virtual {
        for (uint64 i = 0; i < quantity;) {
            _validateAfterTransfer(from, to, startTokenId + i);
            unchecked {
                ++i;
            }
        }
    }

    function _msgSenderERC721A() internal view virtual returns (address) {
        return tx.accounts.dataAccount.key;
    }

    function _validateBeforeTransfer(address from, address to, uint64 tokenId) internal virtual;

    function _validateAfterTransfer(address from, address to, uint64 tokenId) internal virtual;
}