abstract contract Proxy {
    function _delegate(address implementation) internal virtual {
        // delegatecall is not available on Solana.
        // This is a no-op placeholder for the proxy pattern.
    }

    function _implementation() internal view virtual returns (address);

    function _fallback() internal virtual {
        _delegate(_implementation());
    }

    fallback() external virtual {
        _fallback();
    }
}