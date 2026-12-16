// SPDX-License-Identifier: MIT
pragma solidity ^0.8.4;

abstract contract OwnablePermissions {
    function _msgSender() internal view virtual returns (address) {
        return tx.accounts[0].key;
    }

    function _requireCallerIsContractOwner() internal view virtual;
}