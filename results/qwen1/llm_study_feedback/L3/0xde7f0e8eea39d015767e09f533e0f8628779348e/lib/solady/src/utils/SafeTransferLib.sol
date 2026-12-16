// SPDX-License-Identifier: MIT
pragma solidity ^0.8.4;

interface IERC20 {
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function transfer(address to, uint256 amount) external returns (bool);
    function approve(address spender, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
    function totalSupply() external view returns (uint256);
}

interface IERC20Permit {
    function DOMAIN_SEPARATOR() external view returns (bytes32);
    function nonces(address owner) external view returns (uint256);
    function permit(address owner, address spender, uint256 value, uint256 deadline, uint8 v, bytes32 r, bytes32 s) external;
    function permit(address owner, address spender, uint256 nonce, uint256 deadline, bool allowed, uint8 v, bytes32 r, bytes32 s) external;
}

interface IPermit2 {
    function transferFrom(address from, address to, uint160 amount, address token) external;
    function permit(address owner, address token, uint160 amount, uint48 expiration, address spender, uint256 deadline, bytes calldata sig) external;
    function approve(address token, address spender, uint160 amount, uint48 expiration) external;
    function lockdown(address[] calldata tokens, address[] calldata spenders) external;
}

/// @notice Safe ETH and ERC20 transfer library that gracefully handles missing return values.
/// @author Solady (https://github.com/vectorized/solady/blob/main/src/utils/SafeTransferLib.sol)
/// @author Modified from Solmate (https://github.com/transmissions11/solmate/blob/main/src/utils/SafeTransferLib.sol)
/// @author Permit2 operations from (https://github.com/Uniswap/permit2/blob/main/src/libraries/Permit2Lib.sol)
///
/// @dev Note:
/// - For ETH transfers, please use `forceSafeTransferETH` for DoS protection.
library SafeTransferLib {
    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                       CUSTOM ERRORS                        */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev Suggested gas stipend for contract receiving ETH that disallows any storage writes.
    uint256 internal constant GAS_STIPEND_NO_STORAGE_WRITES = 2300;

    /// @dev Suggested gas stipend for contract receiving ETH to perform a few
    /// storage reads and writes, but low enough to prevent griefing.
    uint256 internal constant GAS_STIPEND_NO_GRIEF = 100000;

    /// @dev The unique EIP-712 domain separator for the DAI token contract.
    bytes32 internal constant DAI_DOMAIN_SEPARATOR =
        0xdbb8cf42e1ecb028be3f3dbc922e1d878b963f411dc388ced501601c60f7c6f7;

    /// @dev The address for the WETH9 contract on Ethereum mainnet.
    address internal constant WETH9 = address"11111111111111111111111111111111";

    /// @dev The canonical Permit2 address.
    address internal constant PERMIT2 = address"11111111111111111111111111111112";

    /// @dev The canonical address of the `SELFDESTRUCT` ETH mover.
    address internal constant ETH_MOVER = address"11111111111111111111111111111113";

    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                       ETH OPERATIONS                       */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev Sends `amount` (in lamports) SOL to `to`.
    function safeTransferETH(address to, uint256 amount) internal {
        // On Solana, use tx.accounts.<account_name>.lamports to transfer SOL directly.
        // This is a placeholder as direct address-based send is not available.
        require(false, "Use tx.accounts.lamports for SOL transfers");
    }

    /// @dev Sends all the SOL in the current contract to `to`.
    function safeTransferAllETH(address to) internal {
        // On Solana, use tx.accounts.<account_name>.lamports to transfer SOL directly.
        require(false, "Use tx.accounts.lamports for SOL transfers");
    }

    /// @dev Force sends `amount` (in lamports) SOL to `to`, with a `gasStipend`.
    function forceSafeTransferETH(address to, uint256 amount, uint256 gasStipend) internal {
        // On Solana, use tx.accounts.<account_name>.lamports to transfer SOL directly.
        require(false, "Use tx.accounts.lamports for SOL transfers");
    }

    /// @dev Force sends all the SOL in the current contract to `to`, with a `gasStipend`.
    function forceSafeTransferAllETH(address to, uint256 gasStipend) internal {
        // On Solana, use tx.accounts.<account_name>.lamports to transfer SOL directly.
        require(false, "Use tx.accounts.lamports for SOL transfers");
    }

    /// @dev Force sends `amount` (in lamports) SOL to `to`, with `GAS_STIPEND_NO_GRIEF`.
    function forceSafeTransferETH(address to, uint256 amount) internal {
        // On Solana, use tx.accounts.<account_name>.lamports to transfer SOL directly.
        require(false, "Use tx.accounts.lamports for SOL transfers");
    }

    /// @dev Force sends all the SOL in the current contract to `to`, with `GAS_STIPEND_NO_GRIEF`.
    function forceSafeTransferAllETH(address to) internal {
        // On Solana, use tx.accounts.<account_name>.lamports to transfer SOL directly.
        require(false, "Use tx.accounts.lamports for SOL transfers");
    }

    /// @dev Sends `amount` (in lamports) SOL to `to`, with a `gasStipend`.
    function trySafeTransferETH(address to, uint256 amount, uint256 gasStipend)
        internal
        returns (bool success)
    {
        // On Solana, use tx.accounts.<account_name>.lamports to transfer SOL directly.
        success = false;
    }

    /// @dev Sends all the SOL in the current contract to `to`, with a `gasStipend`.
    function trySafeTransferAllETH(address to, uint256 gasStipend)
        internal
        returns (bool success)
    {
        // On Solana, use tx.accounts.<account_name>.lamports to transfer SOL directly.
        success = false;
    }

    /// @dev Force transfers SOL to `to`, without triggering the fallback (if any).
    function safeMoveETH(address to, uint256 amount) internal returns (address vault) {
        // On Solana, use tx.accounts.<account_name>.lamports to transfer SOL directly.
        require(false, "Use tx.accounts.lamports for SOL transfers");
        vault = address(0);
    }

    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                      ERC20 OPERATIONS                      */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev Sends `amount` of ERC20 `token` from `from` to `to`.
    /// Reverts upon failure.
    function safeTransferFrom(address token, address from, address to, uint256 amount) internal {
        IERC20(token).transferFrom{accounts: [token, from, to]}(from, to, amount);
    }

    /// @dev Sends `amount` of ERC20 `token` from `from` to `to`.
    function trySafeTransferFrom(address token, address from, address to, uint256 amount)
        internal
        returns (bool success)
    {
        (bool ok, bytes memory data) = token.call{accounts: [token, from, to]}(abi.encodeWithSelector(IERC20.transferFrom.selector, from, to, amount));
        if (ok) {
            if (data.length == 0) {
                success = true;
            } else {
                success = abi.decode(data, (bool));
            }
        } else {
            success = false;
        }
    }

    /// @dev Sends all of ERC20 `token` from `from` to `to`.
    /// Reverts upon failure.
    function safeTransferAllFrom(address token, address from, address to)
        internal
        returns (uint256 amount)
    {
        amount = balanceOf(token, from);
        safeTransferFrom(token, from, to, amount);
    }

    /// @dev Sends `amount` of ERC20 `token` from the current contract to `to`.
    /// Reverts upon failure.
    function safeTransfer(address token, address to, uint256 amount) internal {
        IERC20(token).transfer{accounts: [token, to]}(to, amount);
    }

    /// @dev Sends all of ERC20 `token` from the current contract to `to`.
    /// Reverts upon failure.
    function safeTransferAll(address token, address to) internal returns (uint256 amount) {
        amount = balanceOf(token, address(this));
        safeTransfer(token, to, amount);
    }

    /// @dev Sets `amount` of ERC20 `token` for `to` to manage on behalf of the current contract.
    /// Reverts upon failure.
    function safeApprove(address token, address to, uint256 amount) internal {
        IERC20(token).approve{accounts: [token, to]}(to, amount);
    }

    /// @dev Sets `amount` of ERC20 `token` for `to` to manage on behalf of the current contract.
    /// If the initial attempt to approve fails, attempts to reset the approved amount to zero,
    /// then retries the approval again.
    /// Reverts upon failure.
    function safeApproveWithRetry(address token, address to, uint256 amount) internal {
        (bool ok,) = token.call{accounts: [token, to]}(abi.encodeWithSelector(IERC20.approve.selector, to, amount));
        if (!ok) {
            IERC20(token).approve{accounts: [token, to]}(to, 0);
            IERC20(token).approve{accounts: [token, to]}(to, amount);
        }
    }

    /// @dev Returns the amount of ERC20 `token` owned by `account`.
    /// Returns zero if the `token` does not exist.
    function balanceOf(address token, address account) internal view returns (uint256 amount) {
        (bool ok, bytes memory data) = token.call{accounts: [token, account]}(abi.encodeWithSelector(IERC20.balanceOf.selector, account));
        if (ok && data.length >= 32) {
            amount = abi.decode(data, (uint256));
        } else {
            amount = 0;
        }
    }

    /// @dev Performs a `token.balanceOf(account)` check.
    /// `implemented` denotes whether the `token` does not implement `balanceOf`.
    /// `amount` is zero if the `token` does not implement `balanceOf`.
    function checkBalanceOf(address token, address account)
        internal
        view
        returns (bool implemented, uint256 amount)
    {
        (bool ok, bytes memory data) = token.call{accounts: [token, account]}(abi.encodeWithSelector(IERC20.balanceOf.selector, account));
        if (ok && data.length >= 32) {
            implemented = true;
            amount = abi.decode(data, (uint256));
        } else {
            implemented = false;
            amount = 0;
        }
    }

    /// @dev Returns the total supply of the `token`.
    /// Reverts if the token does not exist or does not implement `totalSupply()`.
    function totalSupply(address token) internal view returns (uint256 result) {
        (bool ok, bytes memory data) = token.call{accounts: [token]}(abi.encodeWithSelector(IERC20.totalSupply.selector));
        if (ok && data.length >= 32) {
            result = abi.decode(data, (uint256));
        } else {
            require(false, "TotalSupplyQueryFailed");
        }
    }

    /// @dev Sends `amount` of ERC20 `token` from `from` to `to`.
    /// If the initial attempt fails, try to use Permit2 to transfer the token.
    /// Reverts upon failure.
    function safeTransferFrom2(address token, address from, address to, uint256 amount) internal {
        if (!trySafeTransferFrom(token, from, to, amount)) {
            permit2TransferFrom(token, from, to, amount);
        }
    }

    /// @dev Sends `amount` of ERC20 `token` from `from` to `to` via Permit2.
    /// Reverts upon failure.
    function permit2TransferFrom(address token, address from, address to, uint256 amount)
        internal
    {
        require(amount <= type(uint160).max, "Permit2AmountOverflow");
        IPermit2(PERMIT2).transferFrom{accounts: [PERMIT2, token, from, to]}(from, to, uint160(amount), token);
    }

    /// @dev Permit a user to spend a given amount of
    /// another user's tokens via native EIP-2612 permit if possible, falling
    /// back to Permit2 if native permit fails or is not implemented on the token.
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
        bool success;
        if (token != WETH9) {
            (bool dsOk, bytes memory dsData) = token.call{accounts: [token]}(abi.encodeWithSelector(IERC20Permit.DOMAIN_SEPARATOR.selector));
            if (dsOk && dsData.length >= 32) {
                bytes32 domainSeparator = abi.decode(dsData, (bytes32));
                if (domainSeparator == DAI_DOMAIN_SEPARATOR) {
                    uint256 nonce = 0;
                    (bool nOk, bytes memory nData) = token.call{accounts: [token, owner]}(abi.encodeWithSelector(IERC20Permit.nonces.selector, owner));
                    if (nOk && nData.length >= 32) {
                        nonce = abi.decode(nData, (uint256));
                    }
                    (bool pOk,) = token.call{accounts: [token, owner, spender]}(abi.encodeWithSelector(IERC20Permit.permit.selector, owner, spender, nonce, deadline, amount != 0, v, r, s));
                    if (pOk) {
                        success = true;
                    }
                } else {
                    (bool pOk,) = token.call{accounts: [token, owner, spender]}(abi.encodeWithSelector(IERC20Permit.permit.selector, owner, spender, amount, deadline, v, r, s));
                    if (pOk) {
                        success = true;
                    }
                }
            }
        }
        if (!success) simplePermit2(token, owner, spender, amount, deadline, v, r, s);
    }

    /// @dev Simple permit on the Permit2 contract.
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
        require(amount <= type(uint160).max, "Permit2AmountOverflow");
        bytes memory sig = abi.encodePacked(r, s, v);
        IPermit2(PERMIT2).permit{accounts: [PERMIT2, token, owner, spender]}(owner, token, uint160(amount), type(uint48).max, spender, deadline, sig);
    }

    /// @dev Approves `spender` to spend `amount` of `token` for `address(this)`.
    function permit2Approve(address token, address spender, uint160 amount, uint48 expiration)
        internal
    {
        IPermit2(PERMIT2).approve{accounts: [PERMIT2, token, spender]}(token, spender, amount, expiration);
    }

    /// @dev Revokes an approval for `token` and `spender` for `address(this)`.
    function permit2Lockdown(address token, address spender) internal {
        address[] memory tokens = new address[](1);
        tokens[0] = token;
        address[] memory spenders = new address[](1);
        spenders[0] = spender;
        IPermit2(PERMIT2).lockdown{accounts: [PERMIT2, token, spender]}(tokens, spenders);
    }
}