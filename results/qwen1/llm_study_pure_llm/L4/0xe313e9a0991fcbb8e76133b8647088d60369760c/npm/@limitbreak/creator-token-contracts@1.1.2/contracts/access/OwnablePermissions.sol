// SPDX-License-Identifier: MIT
pragma solidity ^0.8.4;

abstract contract OwnablePermissions {
    function _msgSender() internal view virtual returns (address) {
        return msg.sender;
    }

    function _requireCallerIsContractOwner() internal view virtual;
}