// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

abstract contract Initializable {
    bool private _initialized;

    modifier onlyInitializing() {
        require(!_initialized, "Already initialized");
        _;
    }

    function _disableInitializers() internal virtual {
        _initialized = true;
    }
}

abstract contract ContextUpgradeable is Initializable {
    function __Context_init() internal onlyInitializing {
    }

    function __Context_init_unchained() internal onlyInitializing {
    }

    function _msgSender() internal view virtual returns (address) {
        return address(tx.accounts[0].key);
    }

    function _msgData() internal view virtual returns (bytes memory) {
        return msg.data;
    }

    function _contextSuffixLength() internal view virtual returns (uint256) {
        return 0;
    }
}