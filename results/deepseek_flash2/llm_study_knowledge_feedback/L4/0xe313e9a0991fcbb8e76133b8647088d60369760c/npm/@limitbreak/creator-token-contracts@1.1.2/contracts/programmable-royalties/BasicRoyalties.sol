// SPDX-License-Identifier: MIT

import "solana";

/**
 * @title BasicRoyaltiesBase
 * @author Limit Break, Inc.
 * @dev Base functionality of an NFT mix-in contract implementing the most basic form of programmable royalties.
 */
abstract contract BasicRoyaltiesBase {
    event DefaultRoyaltySet(address indexed receiver, uint64 feeNumerator);
    event TokenRoyaltySet(uint64 indexed tokenId, address indexed receiver, uint64 feeNumerator);

    // Storage for default royalty
    address private _defaultRoyaltyReceiver;
    uint64 private _defaultRoyaltyFeeNumerator;

    // Storage for token royalties
    mapping(uint64 => address) private _tokenRoyaltyReceivers;
    mapping(uint64 => uint64) private _tokenRoyaltyFeeNumerators;

    function royaltyInfo(uint64 tokenId, uint64 salePrice) public view returns (address receiver, uint64 royaltyAmount) {
        address tokenReceiver = _tokenRoyaltyReceivers[tokenId];
        if (tokenReceiver != address(0)) {
            return (tokenReceiver, (salePrice * _tokenRoyaltyFeeNumerators[tokenId]) / 10000);
        }
        return (_defaultRoyaltyReceiver, (salePrice * _defaultRoyaltyFeeNumerator) / 10000);
    }

    function _setDefaultRoyalty(address receiver, uint64 feeNumerator) internal virtual {
        require(receiver != address(0), "ERC2981: invalid receiver");
        require(feeNumerator <= 10000, "ERC2981: royalty fee will exceed salePrice");
        _defaultRoyaltyReceiver = receiver;
        _defaultRoyaltyFeeNumerator = feeNumerator;
        emit DefaultRoyaltySet(receiver, feeNumerator);
    }

    function _setTokenRoyalty(uint64 tokenId, address receiver, uint64 feeNumerator) internal virtual {
        require(receiver != address(0), "ERC2981: invalid receiver");
        require(feeNumerator <= 10000, "ERC2981: royalty fee will exceed salePrice");
        _tokenRoyaltyReceivers[tokenId] = receiver;
        _tokenRoyaltyFeeNumerators[tokenId] = feeNumerator;
        emit TokenRoyaltySet(tokenId, receiver, feeNumerator);
    }

    function _deleteDefaultRoyalty() internal virtual {
        delete _defaultRoyaltyReceiver;
        delete _defaultRoyaltyFeeNumerator;
    }

    function _resetTokenRoyalty(uint64 tokenId) internal virtual {
        delete _tokenRoyaltyReceivers[tokenId];
        delete _tokenRoyaltyFeeNumerators[tokenId];
    }
}

/**
 * @title BasicRoyalties
 * @author Limit Break, Inc.
 * @notice Constructable BasicRoyalties Contract implementation.
 */
abstract contract BasicRoyalties is BasicRoyaltiesBase {
    constructor(address receiver, uint64 feeNumerator) {
        _setDefaultRoyalty(receiver, feeNumerator);
    }
}

/**
 * @title BasicRoyaltiesInitializable
 * @author Limit Break, Inc.
 * @notice Initializable BasicRoyalties Contract implementation to allow for EIP-1167 clones. 
 */
abstract contract BasicRoyaltiesInitializable is BasicRoyaltiesBase {}