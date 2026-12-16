// SPDX-License-Identifier: MIT

interface ITransferValidator {
    @account(readable)
    function applyCollectionTransferPolicy(address caller, address from, address to) external view;
}