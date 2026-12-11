// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.5.0) (token/ERC721/extensions/ERC721Votes.sol)

pragma solidity ^0.8.24;

abstract contract ERC721 {
    mapping(address => uint256) private _balances;

    function balanceOf(address owner) public view virtual returns (uint256) {
        return _balances[owner];
    }

    function _update(address to, uint256 tokenId, address auth) internal virtual returns (address) {
        return address(0);
    }

    function _increaseBalance(address account, uint128 amount) internal virtual {
        _balances[account] += amount;
    }
}

abstract contract Votes {
    event DelegateVotesChanged(address indexed delegate, uint256 previousVotes, uint256 newVotes);

    function _getVotingUnits(address account) internal view virtual returns (uint256);

    function _transferVotingUnits(address from, address to, uint256 amount) internal virtual {
        // Simplified stub for Solang porting
    }
}

/**
 * @dev Extension of ERC-721 to support voting and delegation as implemented by {Votes}, where each individual NFT counts
 * as 1 vote unit.
 *
 * Tokens do not count as votes until they are delegated, because votes must be tracked which incurs an additional cost
 * on every transfer. Token holders can either delegate to a trusted representative who will decide how to make use of
 * the votes in governance decisions, or they can delegate to themselves to be their own representative.
 */
abstract contract ERC721Votes is ERC721, Votes {
    /**
     * @dev See {ERC721-_update}. Adjusts votes when tokens are transferred.
     *
     * Emits a {IVotes-DelegateVotesChanged} event.
     */
    function _update(address to, uint256 tokenId, address auth) internal virtual override returns (address) {
        address previousOwner = super._update(to, tokenId, auth);

        if (previousOwner != address(0)) {
            _transferVotingUnits(previousOwner, to, 1);
        }

        return previousOwner;
    }

    /**
     * @dev Returns the balance of `account`.
     *
     * WARNING: Overriding this function will likely result in incorrect vote tracking.
     */
    function _getVotingUnits(address account) internal view virtual override returns (uint256) {
        return balanceOf(account);
    }

    /**
     * @dev See {ERC721-_increaseBalance}. We need that to account tokens that were minted in batch.
     */
    function _increaseBalance(address account, uint128 amount) internal virtual override {
        super._increaseBalance(account, amount);
        _transferVotingUnits(address(0), account, amount);
    }
}