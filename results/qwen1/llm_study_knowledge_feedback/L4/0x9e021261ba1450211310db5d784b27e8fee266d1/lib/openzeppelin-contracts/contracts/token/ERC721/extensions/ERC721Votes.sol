abstract contract ERC721 {
    function _update(address to, uint64 tokenId, address auth) internal virtual returns (address);
    function balanceOf(address account) public view virtual returns (uint64);
    function _increaseBalance(address account, uint64 amount) internal virtual;
}

abstract contract Votes {
    function _transferVotingUnits(address from, address to, uint64 amount) internal virtual;
    function _getVotingUnits(address account) internal view virtual returns (uint64);
}

abstract contract ERC721Votes is ERC721, Votes {
    function _update(address to, uint64 tokenId, address auth) internal virtual override(ERC721) returns (address) {
        address previousOwner = ERC721._update(to, tokenId, auth);

        _transferVotingUnits(previousOwner, to, 1);

        return previousOwner;
    }

    function _getVotingUnits(address account) internal view virtual override(Votes) returns (uint64) {
        return balanceOf(account);
    }

    function _increaseBalance(address account, uint64 amount) internal virtual override(ERC721) {
        ERC721._increaseBalance(account, amount);
        _transferVotingUnits(address(0), account, amount);
    }
}