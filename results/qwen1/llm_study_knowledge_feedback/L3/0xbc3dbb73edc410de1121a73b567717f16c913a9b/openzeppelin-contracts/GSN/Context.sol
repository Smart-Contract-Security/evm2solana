// SPDX-License-Identifier: MIT

@program_id("Context111111111111111111111111111111111111")
abstract contract Context {
    function _msgSender() internal view virtual returns (address) {
        return tx.accounts.dataAccount.key;
    }

    function _msgData() internal view virtual returns (bytes memory) {
        return msg.data;
    }
}