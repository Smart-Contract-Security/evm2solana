// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

abstract contract ERC721 {
    function _update(address to, uint256 tokenId, address auth) internal virtual returns (address);
    function balanceOf(address account) public view virtual returns (uint256);
    function _increaseBalance(address account, uint128 amount) internal virtual;
}

abstract contract Votes {
    event DelegateVotesChanged(address indexed delegate, uint256 previousVotes, uint256 newVotes);

    function _transferVotingUnits(address from, address to, uint256 amount) internal virtual;
    function _getVotingUnits(address account) internal view virtual returns (uint256);
}

abstract contract ERC721Votes is ERC721, Votes {
    function _update(address to, uint256 tokenId, address auth) internal virtual override returns (address) {
        address previousOwner = super._update(to, tokenId, auth);

        _transferVotingUnits(previousOwner, to, 1);

        return previousOwner;
    }

    function _getVotingUnits(address account) internal view virtual override returns (uint256) {
        return balanceOf(account);
    }

    function _increaseBalance(address account, uint128 amount) internal virtual override {
        super._increaseBalance(account, amount);
        _transferVotingUnits(address(0), account, amount);
    }
}