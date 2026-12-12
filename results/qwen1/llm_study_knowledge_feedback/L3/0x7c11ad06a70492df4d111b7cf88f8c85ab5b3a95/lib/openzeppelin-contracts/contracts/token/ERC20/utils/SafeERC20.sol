// SPDX-License-Identifier: MIT

interface IERC20 {
    function transfer(address to, uint64 value) external returns (bool);
    function transferFrom(address from, address to, uint64 value) external returns (bool);
    function approve(address spender, uint64 value) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint64);
}

interface IERC1363 is IERC20 {
    function transferAndCall(address to, uint64 value, bytes calldata data) external returns (bool);
    function transferFromAndCall(address from, address to, uint64 value, bytes calldata data) external returns (bool);
    function approveAndCall(address to, uint64 value, bytes calldata data) external returns (bool);
}

library SafeERC20 {
    function safeTransfer(IERC20 token, address to, uint64 value) internal {
        if (!_safeTransfer(token, to, value)) {
            revert();
        }
    }

    function safeTransferFrom(IERC20 token, address from, address to, uint64 value) internal {
        if (!_safeTransferFrom(token, from, to, value)) {
            revert();
        }
    }

    function trySafeTransfer(IERC20 token, address to, uint64 value) internal returns (bool) {
        return _safeTransfer(token, to, value);
    }

    function trySafeTransferFrom(IERC20 token, address from, address to, uint64 value) internal returns (bool) {
        return _safeTransferFrom(token, from, to, value);
    }

    function safeIncreaseAllowance(IERC20 token, address spender, uint64 value) internal {
        uint64 oldAllowance = token.allowance(tx.accounts.dataAccount.key, spender);
        forceApprove(token, spender, oldAllowance + value);
    }

    function safeDecreaseAllowance(IERC20 token, address spender, uint64 requestedDecrease) internal {
        uint64 currentAllowance = token.allowance(tx.accounts.dataAccount.key, spender);
        require(currentAllowance >= requestedDecrease);
        forceApprove(token, spender, currentAllowance - requestedDecrease);
    }

    function forceApprove(IERC20 token, address spender, uint64 value) internal {
        if (!_safeApprove(token, spender, value)) {
            if (!_safeApprove(token, spender, 0)) revert();
            if (!_safeApprove(token, spender, value)) revert();
        }
    }

    function transferAndCallRelaxed(IERC1363 token, address to, uint64 value, bytes memory data) internal {
        if (!token.transferAndCall(to, value, data)) {
            revert();
        }
    }

    function transferFromAndCallRelaxed(
        IERC1363 token,
        address from,
        address to,
        uint64 value,
        bytes memory data
    ) internal {
        if (!token.transferFromAndCall(from, to, value, data)) {
            revert();
        }
    }

    function approveAndCallRelaxed(IERC1363 token, address to, uint64 value, bytes memory data) internal {
        if (!token.approveAndCall(to, value, data)) {
            revert();
        }
    }

    function _safeTransfer(IERC20 token, address to, uint64 value) private returns (bool success) {
        success = token.transfer(to, value);
    }

    function _safeTransferFrom(
        IERC20 token,
        address from,
        address to,
        uint64 value
    ) private returns (bool success) {
        success = token.transferFrom(from, to, value);
    }

    function _safeApprove(IERC20 token, address spender, uint64 value) private returns (bool success) {
        success = token.approve(spender, value);
    }
}