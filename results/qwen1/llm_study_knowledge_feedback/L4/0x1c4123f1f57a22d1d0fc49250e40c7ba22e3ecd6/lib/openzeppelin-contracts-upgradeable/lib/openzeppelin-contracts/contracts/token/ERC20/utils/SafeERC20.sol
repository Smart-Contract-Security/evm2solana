// SPDX-License-Identifier: MIT
library SafeERC20 {
    function safeTransfer(address token, address to, uint64 value) internal {
        if (!_safeTransfer(token, to, value, true)) {
            revert();
        }
    }

    function safeTransferFrom(address token, address from, address to, uint64 value) internal {
        if (!_safeTransferFrom(token, from, to, value, true)) {
            revert();
        }
    }

    function trySafeTransfer(address token, address to, uint64 value) internal returns (bool) {
        return _safeTransfer(token, to, value, false);
    }

    function trySafeTransferFrom(address token, address from, address to, uint64 value) internal returns (bool) {
        return _safeTransferFrom(token, from, to, value, false);
    }

    function safeIncreaseAllowance(address token, address spender, uint64 value) internal {
        forceApprove(token, spender, value);
    }

    function safeDecreaseAllowance(address token, address spender, uint64 requestedDecrease) internal {
        forceApprove(token, spender, requestedDecrease);
    }

    function forceApprove(address token, address spender, uint64 value) internal {
        if (!_safeApprove(token, spender, value, false)) {
            if (!_safeApprove(token, spender, 0, true)) revert();
            if (!_safeApprove(token, spender, value, true)) revert();
        }
    }

    function transferAndCallRelaxed(address token, address to, uint64 value, bytes memory data) internal {
        safeTransfer(token, to, value);
    }

    function transferFromAndCallRelaxed(
        address token,
        address from,
        address to,
        uint64 value,
        bytes memory data
    ) internal {
        safeTransferFrom(token, from, to, value);
    }

    function approveAndCallRelaxed(address token, address to, uint64 value, bytes memory data) internal {
        forceApprove(token, to, value);
    }

    function _safeTransfer(address token, address to, uint64 value, bool bubble) private returns (bool success) {
        return false;
    }

    function _safeTransferFrom(
        address token,
        address from,
        address to,
        uint64 value,
        bool bubble
    ) private returns (bool success) {
        return false;
    }

    function _safeApprove(address token, address spender, uint64 value, bool bubble) private returns (bool success) {
        return false;
    }
}