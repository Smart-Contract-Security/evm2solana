abstract contract ERC20PausableUpgradeable {
    bool private _initialized;
    bool private _initializing;
    bool private _paused;

    mapping(address => uint64) private _balances;
    mapping(address => mapping(address => uint64)) private _allowances;
    uint64 private _totalSupply;
    string private _name;
    string private _symbol;

    modifier onlyInitializing() {
        require(_initializing || !_initialized);
        _;
    }

    modifier whenNotPaused() {
        require(!_paused);
        _;
    }

    function __ERC20Pausable_init() internal onlyInitializing {
        __Pausable_init_unchained();
    }

    function __Pausable_init_unchained() internal onlyInitializing {
        _paused = false;
    }

    function __ERC20Pausable_init_unchained() internal onlyInitializing {
    }

    function _update(address from, address to, uint64 value) internal virtual whenNotPaused {
        if (from != address(0)) {
            require(_balances[from] >= value);
            _balances[from] -= value;
        } else {
            _totalSupply += value;
        }
        if (to != address(0)) {
            _balances[to] += value;
        } else {
            _totalSupply -= value;
        }
    }

    function paused() public view returns (bool) {
        return _paused;
    }

    function _pause() internal {
        _paused = true;
    }

    function _unpause() internal {
        _paused = false;
    }
}