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
    function safeTransfer(address token, address to, uint64 value) internal {
        if (!_safeTransfer(token, to, value)) {
            revert();
        }
    }

    function safeTransferFrom(address token, address from, address to, uint64 value) internal {
        if (!_safeTransferFrom(token, from, to, value)) {
            revert();
        }
    }

    function trySafeTransfer(address token, address to, uint64 value) internal returns (bool) {
        return _safeTransfer(token, to, value);
    }

    function trySafeTransferFrom(address token, address from, address to, uint64 value) internal returns (bool) {
        return _safeTransferFrom(token, from, to, value);
    }

    function safeIncreaseAllowance(address token, address spender, uint64 value) internal {
        uint64 oldAllowance = IERC20(token).allowance(tx.accounts.dataAccount.key, spender);
        forceApprove(token, spender, oldAllowance + value);
    }

    function safeDecreaseAllowance(address token, address spender, uint64 requestedDecrease) internal {
        uint64 currentAllowance = IERC20(token).allowance(tx.accounts.dataAccount.key, spender);
        if (currentAllowance < requestedDecrease) {
            revert();
        }
        forceApprove(token, spender, currentAllowance - requestedDecrease);
    }

    function forceApprove(address token, address spender, uint64 value) internal {
        if (!_safeApprove(token, spender, value)) {
            if (!_safeApprove(token, spender, 0)) revert();
            if (!_safeApprove(token, spender, value)) revert();
        }
    }

    function transferAndCallRelaxed(address token, address to, uint64 value, bytes memory data) internal {
        if (!IERC1363(token).transferAndCall(to, value, data)) {
            revert();
        }
    }

    function transferFromAndCallRelaxed(
        address token,
        address from,
        address to,
        uint64 value,
        bytes memory data
    ) internal {
        if (!IERC1363(token).transferFromAndCall(from, to, value, data)) {
            revert();
        }
    }

    function approveAndCallRelaxed(address token, address to, uint64 value, bytes memory data) internal {
        if (!IERC1363(token).approveAndCall(to, value, data)) {
            revert();
        }
    }

    function _safeTransfer(address token, address to, uint64 value) private returns (bool success) {
        success = IERC20(token).transfer(to, value);
    }

    function _safeTransferFrom(
        address token,
        address from,
        address to,
        uint64 value
    ) private returns (bool success) {
        success = IERC20(token).transferFrom(from, to, value);
    }

    function _safeApprove(address token, address spender, uint64 value) private returns (bool success) {
        success = IERC20(token).approve(spender, value);
    }
}