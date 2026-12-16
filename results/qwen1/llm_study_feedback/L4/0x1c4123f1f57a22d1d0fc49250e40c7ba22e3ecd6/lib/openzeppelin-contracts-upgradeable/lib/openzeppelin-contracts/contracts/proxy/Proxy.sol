// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

abstract contract Proxy {
    function _delegate(address implementation) internal virtual {
        (bool success, bytes memory returndata) = implementation.call{accounts: []}(msg.data);
        if (!success) {
            uint256 len = returndata.length;
            assembly {
                revert(add(returndata, 0x20), len)
            }
        }
        uint256 len = returndata.length;
        assembly {
            return(add(returndata, 0x20), len)
        }
    }

    function _implementation() internal view virtual returns (address);

    function _fallback() internal virtual {
        _delegate(_implementation());
    }

    fallback() external virtual {
        _fallback();
    }
}