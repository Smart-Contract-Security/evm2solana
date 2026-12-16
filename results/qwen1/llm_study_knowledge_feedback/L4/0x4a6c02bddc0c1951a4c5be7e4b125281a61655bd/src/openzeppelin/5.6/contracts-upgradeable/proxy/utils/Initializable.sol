abstract contract Initializable {
    struct InitializableStorage {
        uint64 _initialized;
        bool _initializing;
    }

    InitializableStorage private _storage;

    event Initialized(uint64 version);

    modifier initializer() {
        bool isTopLevelCall = !_storage._initializing;
        uint64 initialized = _storage._initialized;

        bool initialSetup = initialized == 0 && isTopLevelCall;
        bool construction = initialized == 1;

        require(initialSetup || construction, "InvalidInitialization");
        _storage._initialized = 1;
        if (isTopLevelCall) {
            _storage._initializing = true;
        }
        _;
        if (isTopLevelCall) {
            _storage._initializing = false;
            emit Initialized(1);
        }
    }

    modifier reinitializer(uint64 version) {
        require(!_storage._initializing && _storage._initialized < version, "InvalidInitialization");
        _storage._initialized = version;
        _storage._initializing = true;
        _;
        _storage._initializing = false;
        emit Initialized(version);
    }

    modifier onlyInitializing() {
        _checkInitializing();
        _;
    }

    function _checkInitializing() internal view virtual {
        require(_isInitializing(), "NotInitializing");
    }

    function _disableInitializers() internal virtual {
        require(!_storage._initializing, "InvalidInitialization");
        if (_storage._initialized != type(uint64).max) {
            _storage._initialized = type(uint64).max;
            emit Initialized(type(uint64).max);
        }
    }

    function _getInitializedVersion() internal view returns (uint64) {
        return _storage._initialized;
    }

    function _isInitializing() internal view returns (bool) {
        return _storage._initializing;
    }

    function _initializableStorageSlot() internal pure virtual returns (bytes32) {
        return hex"f0c57e16840df040f15088dc2f81fe391c3923bec73e23a9662efc9c229c6a00";
    }

    function _getInitializableStorage() internal view returns (InitializableStorage storage) {
        return _storage;
    }
}