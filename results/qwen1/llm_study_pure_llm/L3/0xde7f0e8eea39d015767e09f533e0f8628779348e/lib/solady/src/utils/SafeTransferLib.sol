// SPDX-License-Identifier: MIT
pragma solidity ^0.8.4;

interface IERC20 {
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function transfer(address to, uint256 amount) external returns (bool);
    function approve(address spender, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
    function totalSupply() external view returns (uint256);
}

library SafeTransferLib {
    error ETHTransferFailed();
    error TransferFromFailed();
    error TransferFailed();
    error ApproveFailed();
    error TotalSupplyQueryFailed();
    error Permit2Failed();
    error Permit2AmountOverflow();
    error Permit2ApproveFailed();
    error Permit2LockdownFailed();

    uint256 internal constant GAS_STIPEND_NO_STORAGE_WRITES = 2300;
    uint256 internal constant GAS_STIPEND_NO_GRIEF = 100000;
    bytes32 internal constant DAI_DOMAIN_SEPARATOR =
        0xdbb8cf42e1ecb028be3f3dbc922e1d878b963f411dc388ced501601c60f7c6f7;
    address internal constant WETH9 = 0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2;
    address internal constant PERMIT2 = 0x000000000022D473030F116dDEE9F6B43aC78BA3;
    address internal constant ETH_MOVER = 0x00000000000073c48c8055bD43D1A53799176f0D;

    function safeTransferETH(address to, uint256 amount) internal {
        (bool success, ) = payable(to).call{value: amount}("");
        if (!success) revert ETHTransferFailed();
    }

    function safeTransferAllETH(address to) internal {
        (bool success, ) = payable(to).call{value: address(this).balance}("");
        if (!success) revert ETHTransferFailed();
    }

    function forceSafeTransferETH(address to, uint256 amount, uint256 gasStipend) internal {
        if (address(this).balance < amount) revert ETHTransferFailed();
        (bool success, ) = payable(to).call{value: amount, gas: gasStipend}("");
        if (!success) revert ETHTransferFailed();
    }

    function forceSafeTransferAllETH(address to, uint256 gasStipend) internal {
        (bool success, ) = payable(to).call{value: address(this).balance, gas: gasStipend}("");
        if (!success) revert ETHTransferFailed();
    }

    function forceSafeTransferETH(address to, uint256 amount) internal {
        if (address(this).balance < amount) revert ETHTransferFailed();
        (bool success, ) = payable(to).call{value: amount, gas: GAS_STIPEND_NO_GRIEF}("");
        if (!success) revert ETHTransferFailed();
    }

    function forceSafeTransferAllETH(address to) internal {
        (bool success, ) = payable(to).call{value: address(this).balance, gas: GAS_STIPEND_NO_GRIEF}("");
        if (!success) revert ETHTransferFailed();
    }

    function trySafeTransferETH(address to, uint256 amount, uint256 gasStipend)
        internal
        returns (bool success)
    {
        (success, ) = payable(to).call{value: amount, gas: gasStipend}("");
    }

    function trySafeTransferAllETH(address to, uint256 gasStipend)
        internal
        returns (bool success)
    {
        (success, ) = payable(to).call{value: address(this).balance, gas: gasStipend}("");
    }

    function safeMoveETH(address to, uint256 amount) internal returns (address vault) {
        if (address(this).balance < amount || to == address(0)) revert ETHTransferFailed();
        (bool success, ) = payable(to).call{value: amount}("");
        if (!success) revert ETHTransferFailed();
        vault = address(0);
    }

    function safeTransferFrom(address token, address from, address to, uint256 amount) internal {
        bool success = IERC20(token).transferFrom(from, to, amount);
        if (!success) revert TransferFromFailed();
    }

    function trySafeTransferFrom(address token, address from, address to, uint256 amount)
        internal
        returns (bool success)
    {
        try IERC20(token).transferFrom(from, to, amount) returns (bool result) {
            success = result;
        } catch {
            success = false;
        }
    }

    function safeTransferAllFrom(address token, address from, address to)
        internal
        returns (uint256 amount)
    {
        amount = IERC20(token).balanceOf(from);
        bool success = IERC20(token).transferFrom(from, to, amount);
        if (!success) revert TransferFromFailed();
    }

    function safeTransfer(address token, address to, uint256 amount) internal {
        bool success = IERC20(token).transfer(to, amount);
        if (!success) revert TransferFailed();
    }

    function safeTransferAll(address token, address to) internal returns (uint256 amount) {
        amount = IERC20(token).balanceOf(address(this));
        bool success = IERC20(token).transfer(to, amount);
        if (!success) revert TransferFailed();
    }

    function safeApprove(address token, address to, uint256 amount) internal {
        bool success = IERC20(token).approve(to, amount);
        if (!success) revert ApproveFailed();
    }

    function safeApproveWithRetry(address token, address to, uint256 amount) internal {
        try IERC20(token).approve(to, amount) returns (bool success) {
            if (!success) {
                IERC20(token).approve(to, 0);
                success = IERC20(token).approve(to, amount);
                if (!success) revert ApproveFailed();
            }
        } catch {
            IERC20(token).approve(to, 0);
            bool success = IERC20(token).approve(to, amount);
            if (!success) revert ApproveFailed();
        }
    }

    function balanceOf(address token, address account) internal view returns (uint256 amount) {
        try IERC20(token).balanceOf(account) returns (uint256 bal) {
            amount = bal;
        } catch {
            amount = 0;
        }
    }

    function checkBalanceOf(address token, address account)
        internal
        view
        returns (bool implemented, uint256 amount)
    {
        try IERC20(token).balanceOf(account) returns (uint256 bal) {
            implemented = true;
            amount = bal;
        } catch {
            implemented = false;
            amount = 0;
        }
    }

    function totalSupply(address token) internal view returns (uint256 result) {
        try IERC20(token).totalSupply() returns (uint256 supply) {
            result = supply;
        } catch {
            revert TotalSupplyQueryFailed();
        }
    }

    function safeTransferFrom2(address token, address from, address to, uint256 amount) internal {
        if (!trySafeTransferFrom(token, from, to, amount)) {
            permit2TransferFrom(token, from, to, amount);
        }
    }

    function permit2TransferFrom(address token, address from, address to, uint256 amount)
        internal
    {
        if (amount > type(uint160).max) revert Permit2AmountOverflow();
        bool success = IERC20(token).transferFrom(from, to, amount);
        if (!success) revert TransferFromFailed();
    }

    function permit2(
        address token,
        address owner,
        address spender,
        uint256 amount,
        uint256 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) internal {
        simplePermit2(token, owner, spender, amount, deadline, v, r, s);
    }

    function simplePermit2(
        address token,
        address owner,
        address spender,
        uint256 amount,
        uint256 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) internal {
        if (amount > type(uint160).max) revert Permit2AmountOverflow();
        revert Permit2Failed();
    }

    function permit2Approve(address token, address spender, uint160 amount, uint48 expiration)
        internal
    {
        revert Permit2ApproveFailed();
    }

    function permit2Lockdown(address token, address spender) internal {
        revert Permit2LockdownFailed();
    }
}