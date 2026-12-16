// SPDX-License-Identifier: MIT

pragma solidity ^0.8.0;

@program_id("Context111111111111111111111111111111111111")
abstract contract Context {
    function _msgSender() internal view virtual returns (address) {
        return tx.accounts[0].key;
    }

    function _msgData() internal view virtual returns (bytes memory) {
        return msg.data;
    }
}