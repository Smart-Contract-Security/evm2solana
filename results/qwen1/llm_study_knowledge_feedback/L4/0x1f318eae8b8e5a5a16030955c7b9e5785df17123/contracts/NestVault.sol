contract NestVault {
    address private _share;
    address private _permit2;
    address private _accountant;
    address private _asset;
    address private _owner;
    uint64 private _minRate;
    address private _operatorRegistry;
    bool private _initialized;

    constructor(address _shareAddr, address _permit2Addr) {
        _share = _shareAddr;
        _permit2 = _permit2Addr;
        _initialized = true;
    }

    function initialize(
        address accountant,
        address asset,
        address owner,
        uint64 minRate,
        address operatorRegistry
    ) external virtual {
        require(!_initialized);
        _initialized = true;
        _accountant = accountant;
        _asset = asset;
        _owner = owner;
        _minRate = minRate;
        _operatorRegistry = operatorRegistry;
    }

    function version() public pure returns (string memory) {
        return "1.1.0";
    }

    function deposit(uint64 _assets, address _receiver) public virtual returns (uint64) {
        return _assets;
    }

    function mint(uint64 _shares, address _receiver) public virtual returns (uint64) {
        return _shares;
    }
}