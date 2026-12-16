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
        // On Solana, we cannot check code length directly.
        // We attempt the call and check if it succeeds.
        bool success;
        bytes8 retval;
        (success, retval) = callOnERC721Received(to, operator, from, tokenId, data);
        if (!success) {
            // Non-IERC721Receiver implementer or call failed
            revert("ERC721InvalidReceiver");
        }
        if (retval != IERC721Receiver.onERC721Received.selector) {
            // Token rejected
            revert("ERC721InvalidReceiver");
        }
    }

    function callOnERC721Received(
        address to,
        address operator,
        address from,
        uint64 tokenId,
        bytes memory data
    ) internal returns (bool, bytes8) {
        // On Solana, external calls require the target program to be specified.
        // We use the @program_id annotation to specify the target program.
        // Since we don't have the program ID at compile time, we use a low-level call.
        // This is a simplified version - in practice, you'd need to handle account management.
        bytes memory callData = abi.encodeWithSelector(
            IERC721Receiver.onERC721Received.selector,
            operator,
            from,
            tokenId,
            data
        );
        
        // Attempt the external call
        // On Solana, this would require the target program to be specified via @program_id
        // and the necessary accounts to be provided.
        // For this library function, we assume the caller provides the necessary context.
        bool success = false;
        bytes8 result = 0x0000000000000000;
        
        // In a real Solana implementation, this would use the program call mechanism
        // with proper account management. Since this is a library function without
        // access to the transaction accounts, we return false to indicate the call
        // cannot be performed in this context.
        return (success, result);
    }
}