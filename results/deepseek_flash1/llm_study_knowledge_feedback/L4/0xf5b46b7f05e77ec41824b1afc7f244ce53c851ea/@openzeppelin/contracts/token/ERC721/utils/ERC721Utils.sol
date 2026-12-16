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
        // On Solana, we cannot check if an address has code using to.code.length.
        // Instead, we attempt the call and check the return value.
        // If the call fails, it will revert automatically.
        bytes4 retval = IERC721Receiver(to).onERC721Received(operator, from, tokenId, data);
        if (retval != IERC721Receiver.onERC721Received.selector) {
            // Token rejected - revert with a simple message
            revert("ERC721: transfer to non ERC721Receiver implementer");
        }
    }
}