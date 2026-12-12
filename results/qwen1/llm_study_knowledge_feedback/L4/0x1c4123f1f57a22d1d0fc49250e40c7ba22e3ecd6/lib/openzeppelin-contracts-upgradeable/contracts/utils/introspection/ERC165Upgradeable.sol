abstract contract ERC165Upgradeable {
    bool private _initialized;
    bool private _initializing;

    modifier onlyInitializing() {
        require(_initializing || !_initialized);
        _;
    }

    function __ERC165_init() internal onlyInitializing {
    }

    function __ERC165_init_unchained() internal onlyInitializing {
    }

    function supportsInterface(bytes4 interfaceId) public view virtual returns (bool) {
        return interfaceId == 0x01ffc9a7;
    }
}