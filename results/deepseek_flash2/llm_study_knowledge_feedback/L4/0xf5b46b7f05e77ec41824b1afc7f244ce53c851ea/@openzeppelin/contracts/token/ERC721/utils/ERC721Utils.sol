// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.5.0) (token/ERC721/utils/ERC721Utils.sol)

import {IERC721Receiver} from "../IERC721Receiver.sol";
import {IERC721Errors} from "../../../interfaces/draft-IERC6093.sol";

library ERC721Utils {
    function checkOnERC721Received(
        address operator,
        address from,
        address to,
        uint64 tokenId,
        bytes memory data
    ) internal {
        // On Solana, we cannot check code length of an address directly.
        // We attempt the call and handle failure gracefully.
        // If the call fails, we revert with a generic error.
        bytes4 retval = IERC721Receiver(to).onERC721Received(operator, from, tokenId, data);
        if (retval != IERC721Receiver.onERC721Received.selector) {
            revert("ERC721InvalidReceiver");
        }
    }
}