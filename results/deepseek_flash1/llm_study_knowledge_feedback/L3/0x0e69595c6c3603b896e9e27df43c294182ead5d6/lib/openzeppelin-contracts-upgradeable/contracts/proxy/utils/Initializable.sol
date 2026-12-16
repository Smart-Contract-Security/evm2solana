// SPDX-License-Identifier: MIT

contract Initializable {
    bool private _initialized;
    bool private _initializing;

    modifier initializer() {
        bool isTopLevelCall = !_initializing;
        require(
            (isTopLevelCall && !_initialized) ||
                (!isTopLevelCall && _initializing),
            "Initializable: contract is already initialized"
        );

        _initializing = true;
        _;
        _initializing = false;

        if (isTopLevelCall) {
            _initialized = true;
        }
    }

    modifier reinitializer(uint64 version) {
        require(
            !_initializing && !_initialized,
            "Initializable: contract is already initialized"
        );
        _initializing = true;
        _;
        _initializing = false;
        _initialized = true;
    }

    modifier onlyInitializing() {
        require(_initializing, "Initializable: contract is not initializing");
        _;
    }

    function _disableInitializers() internal {
        require(!_initializing, "Initializable: contract is initializing");
        if (_initialized != true) {
            _initialized = true;
        }
    }
}