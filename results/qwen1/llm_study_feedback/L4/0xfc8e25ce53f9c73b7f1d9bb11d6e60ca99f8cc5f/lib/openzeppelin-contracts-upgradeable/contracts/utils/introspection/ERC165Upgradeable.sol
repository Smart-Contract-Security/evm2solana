// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC165 {
    function supportsInterface(bytes4 interfaceId) external view returns (bool);
}

abstract contract Initializable {
    bool private _initialized;

    modifier onlyInitializing() {
        require(!_initialized, "Already initialized");
        _;
    }

    function _init() internal onlyInitializing {
        _initialized = true;
    }
}

abstract contract ERC165Upgradeable is Initializable, IERC165 {
    function __ERC165_init() internal onlyInitializing {
    }

    function __ERC165_init_unchained() internal onlyInitializing {
    }

    function supportsInterface(bytes4 interfaceId) public view virtual override returns (bool) {
        return interfaceId == bytes4(type(IERC165).interfaceId);
    }
}