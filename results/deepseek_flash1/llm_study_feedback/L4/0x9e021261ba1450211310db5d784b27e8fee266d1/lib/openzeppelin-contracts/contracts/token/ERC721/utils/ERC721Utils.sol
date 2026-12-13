// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.5.0) (token/ERC721/utils/ERC721Utils.sol)

pragma solidity ^0.8.20;

import {IERC721Receiver} from "../IERC721Receiver.sol";
import {IERC721Errors} from "../../../interfaces/draft-IERC6093.sol";

/**
 * @dev Library that provides common ERC-721 utility functions.
 *
 * See https://eips.ethereum.org/EIPS/eip-721[ERC-721].
 *
 * _Available since v5.1._
 */
library ERC721Utils {
    /**
     * @dev Performs an acceptance check for the provided `operator` by calling {IERC721Receiver-onERC721Received}
     * on the `to` address. The `operator` is generally the address that initiated the token transfer (i.e. `msg.sender`).
     *
     * The acceptance call is not executed and treated as a no-op if the target address doesn't contain code (i.e. an EOA).
     * Otherwise, the recipient must implement {IERC721Receiver-onERC721Received} and return the acceptance magic value to accept
     * the transfer.
     */
    function checkOnERC721Received(
        address operator,
        address from,
        address to,
        uint256 tokenId,
        bytes memory data
    ) internal {
        // On Solana, all addresses are considered to have code (program accounts).
        // Attempt the call unconditionally; if the target is not a program or
        // doesn't implement the interface, the call will fail and be caught.
        // Since try-catch is not supported on Solana, we use a low-level call
        // to check if the recipient implements the interface.
        (bool success, bytes memory result) = to.call{accounts: []}(
            abi.encodeWithSelector(
                IERC721Receiver.onERC721Received.selector,
                operator,
                from,
                tokenId,
                data
            )
        );

        if (!success) {
            // If the call failed, check if there was a revert reason
            if (result.length == 0) {
                // non-IERC721Receiver implementer
                revert IERC721Errors.ERC721InvalidReceiver(to);
            } else {
                // Bubble up the revert reason
                assembly ("memory-safe") {
                    revert(add(result, 0x20), mload(result))
                }
            }
        } else {
            // Decode the return value
            bytes4 retval = abi.decode(result, (bytes4));
            if (retval != IERC721Receiver.onERC721Received.selector) {
                // Token rejected
                revert IERC721Errors.ERC721InvalidReceiver(to);
            }
        }
    }
}