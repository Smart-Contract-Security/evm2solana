// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.4.0) (interfaces/draft-IERC6093.sol)

/**
 * @dev Standard ERC-20 Errors
 * Interface of the https://eips.ethereum.org/EIPS/eip-6093[ERC-6093] custom errors for ERC-20 tokens.
 * Note: Error definitions are not yet working for Solana. Functions are provided as placeholders.
 */
interface IERC20Errors {
    function ERC20InsufficientBalance(address sender, uint64 balance, uint64 needed) external pure;
    function ERC20InvalidSender(address sender) external pure;
    function ERC20InvalidReceiver(address receiver) external pure;
    function ERC20InsufficientAllowance(address spender, uint64 allowance, uint64 needed) external pure;
    function ERC20InvalidApprover(address approver) external pure;
    function ERC20InvalidSpender(address spender) external pure;
}

/**
 * @dev Standard ERC-721 Errors
 * Interface of the https://eips.ethereum.org/EIPS/eip-6093[ERC-6093] custom errors for ERC-721 tokens.
 * Note: Error definitions are not yet working for Solana. Functions are provided as placeholders.
 */
interface IERC721Errors {
    function ERC721InvalidOwner(address owner) external pure;
    function ERC721NonexistentToken(uint64 tokenId) external pure;
    function ERC721IncorrectOwner(address sender, uint64 tokenId, address owner) external pure;
    function ERC721InvalidSender(address sender) external pure;
    function ERC721InvalidReceiver(address receiver) external pure;
    function ERC721InsufficientApproval(address operator, uint64 tokenId) external pure;
    function ERC721InvalidApprover(address approver) external pure;
    function ERC721InvalidOperator(address operator) external pure;
}

/**
 * @dev Standard ERC-1155 Errors
 * Interface of the https://eips.ethereum.org/EIPS/eip-6093[ERC-6093] custom errors for ERC-1155 tokens.
 * Note: Error definitions are not yet working for Solana. Functions are provided as placeholders.
 */
interface IERC1155Errors {
    function ERC1155InsufficientBalance(address sender, uint64 balance, uint64 needed, uint64 tokenId) external pure;
    function ERC1155InvalidSender(address sender) external pure;
    function ERC1155InvalidReceiver(address receiver) external pure;
    function ERC1155MissingApprovalForAll(address operator, address owner) external pure;
    function ERC1155InvalidApprover(address approver) external pure;
    function ERC1155InvalidOperator(address operator) external pure;
    function ERC1155InvalidArrayLength(uint64 idsLength, uint64 valuesLength) external pure;
}