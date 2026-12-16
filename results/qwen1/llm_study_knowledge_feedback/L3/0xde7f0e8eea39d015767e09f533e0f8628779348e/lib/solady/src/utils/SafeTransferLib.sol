library SafeTransferLib {
    uint64 internal constant GAS_STIPEND_NO_STORAGE_WRITES = 2300;
    uint64 internal constant GAS_STIPEND_NO_GRIEF = 100000;

    bytes32 internal constant DAI_DOMAIN_SEPARATOR =
        0xdbb8cf42e1ecb028be3f3dbc922e1d878b963f411dc388ced501601c60f7c6f7;

    address internal constant WETH9 = address"11111111111111111111111111111111";
    address internal constant PERMIT2 = address"11111111111111111111111111111111";
    address internal constant ETH_MOVER = address"11111111111111111111111111111111";

    function safeTransferETH(address to, uint64 amount) internal pure {
        revert();
    }

    function safeTransferAllETH(address to) internal pure {
        revert();
    }

    function forceSafeTransferETH(address to, uint64 amount, uint64 gasStipend) internal pure {
        revert();
    }

    function forceSafeTransferAllETH(address to, uint64 gasStipend) internal pure {
        revert();
    }

    function forceSafeTransferETH(address to, uint64 amount) internal pure {
        revert();
    }

    function forceSafeTransferAllETH(address to) internal pure {
        revert();
    }

    function trySafeTransferETH(address to, uint64 amount, uint64 gasStipend)
        internal
        pure
        returns (bool success)
    {
        return false;
    }

    function trySafeTransferAllETH(address to, uint64 gasStipend)
        internal
        pure
        returns (bool success)
    {
        return false;
    }

    function safeMoveETH(address to, uint64 amount) internal pure returns (address vault) {
        revert();
    }

    function safeTransferFrom(address token, address from, address to, uint64 amount) internal pure {
        revert();
    }

    function trySafeTransferFrom(address token, address from, address to, uint64 amount)
        internal
        pure
        returns (bool success)
    {
        return false;
    }

    function safeTransferAllFrom(address token, address from, address to)
        internal
        pure
        returns (uint64 amount)
    {
        revert();
    }

    function safeTransfer(address token, address to, uint64 amount) internal pure {
        revert();
    }

    function safeTransferAll(address token, address to) internal pure returns (uint64 amount) {
        revert();
    }

    function safeApprove(address token, address to, uint64 amount) internal pure {
        revert();
    }

    function safeApproveWithRetry(address token, address to, uint64 amount) internal pure {
        revert();
    }

    function balanceOf(address token, address account) internal pure returns (uint64 amount) {
        return 0;
    }

    function checkBalanceOf(address token, address account)
        internal
        pure
        returns (bool implemented, uint64 amount)
    {
        return (false, 0);
    }

    function totalSupply(address token) internal pure returns (uint64 result) {
        revert();
    }

    function safeTransferFrom2(address token, address from, address to, uint64 amount) internal pure {
        revert();
    }

    function permit2TransferFrom(address token, address from, address to, uint64 amount)
        internal
        pure
    {
        revert();
    }

    function permit2(
        address token,
        address owner,
        address spender,
        uint64 amount,
        uint64 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) internal pure {
        revert();
    }

    function simplePermit2(
        address token,
        address owner,
        address spender,
        uint64 amount,
        uint64 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) internal pure {
        revert();
    }

    function permit2Approve(address token, address spender, uint64 amount, uint64 expiration)
        internal
        pure
    {
        revert();
    }

    function permit2Lockdown(address token, address spender) internal pure {
        revert();
    }
}