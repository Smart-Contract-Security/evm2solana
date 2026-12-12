contract Initializable {
    bool private _initialized;

    modifier initializer() {
        require(!_initialized);
        _initialized = true;
        _;
    }
}