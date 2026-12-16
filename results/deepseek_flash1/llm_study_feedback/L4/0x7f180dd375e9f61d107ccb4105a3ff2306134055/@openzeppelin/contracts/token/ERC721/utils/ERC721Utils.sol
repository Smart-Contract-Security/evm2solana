// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.5.0) (token/ERC721/utils/ERC721Utils.sol)

pragma solidity ^0.8.20;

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
        // On Solana, all accounts are programs and may have code. We attempt the call
        // and handle failures gracefully.
        // Since try-catch is not supported on Solana, we use a low-level call and
        // manually decode the return value or revert reason.
        (bool success, bytes memory result) = address(to).call(
            abi.encodeWithSelector(bytes4(keccak256("onERC721Received(address,address,uint256,bytes)")), operator, from, tokenId, data)
        );
        
        if (success) {
            // Decode the return value
            if (result.length >= 32) {
                bytes4 retval = abi.decode(result, (bytes4));
                if (retval != bytes4(keccak256("onERC721Received(address,address,uint256,bytes)"))) {
                    // Token rejected
                    revert IERC721Errors.ERC721InvalidReceiver(to);
                }
            } else {
                // Invalid return data
                revert IERC721Errors.ERC721InvalidReceiver(to);
            }
        } else {
            // Call failed - check if there's a revert reason
            if (result.length == 0) {
                // non-IERC721Receiver implementer
                revert IERC721Errors.ERC721InvalidReceiver(to);
            } else {
                // Propagate the revert reason
                assembly ("memory-safe") {
                    revert(add(result, 0x20), mload(result))
                }
            }
        }
    }
}