// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.0.0) (proxy/utils/Initializable.sol)

abstract contract Initializable {
    struct InitializableStorage {
        uint64 _initialized;
        bool _initializing;
    }

    InitializableStorage private _storage;

    event Initialized(uint64 version);

    modifier initializer() {
        InitializableStorage storage $ = _storage;

        bool isTopLevelCall = !$._initializing;
        uint64 initialized = $._initialized;

        bool initialSetup = initialized == 0 && isTopLevelCall;
        bool construction = initialized == 1;

        if (!initialSetup && !construction) {
            revert("InvalidInitialization");
        }
        $._initialized = 1;
        if (isTopLevelCall) {
            $._initializing = true;
        }
        _;
        if (isTopLevelCall) {
            $._initializing = false;
            emit Initialized(1);
        }
    }

    modifier reinitializer(uint64 version) {
        InitializableStorage storage $ = _storage;

        if ($._initializing || $._initialized >= version) {
            revert("InvalidInitialization");
        }
        $._initialized = version;
        $._initializing = true;
        _;
        $._initializing = false;
        emit Initialized(version);
    }

    modifier onlyInitializing() {
        _checkInitializing();
        _;
    }

    function _checkInitializing() internal view virtual {
        if (!_isInitializing()) {
            revert("NotInitializing");
        }
    }

    function _disableInitializers() internal virtual {
        InitializableStorage storage $ = _storage;

        if ($._initializing) {
            revert("InvalidInitialization");
        }
        if ($._initialized != type(uint64).max) {
            $._initialized = type(uint64).max;
            emit Initialized(type(uint64).max);
        }
    }

    function _getInitializedVersion() internal view returns (uint64) {
        return _storage._initialized;
    }

    function _isInitializing() internal view returns (bool) {
        return _storage._initializing;
    }
}