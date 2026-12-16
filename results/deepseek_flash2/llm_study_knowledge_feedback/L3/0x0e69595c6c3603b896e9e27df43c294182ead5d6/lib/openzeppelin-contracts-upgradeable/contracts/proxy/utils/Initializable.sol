// SPDX-License-Identifier: MIT

contract InitializablePort {
    uint256 public value;
    bool public initialized;

    function initialize(uint256 _value) public {
        require(!initialized, "Already initialized");
        value = _value;
        initialized = true;
    }

    function getValue() public view returns (uint256) {
        return value;
    }

    function isInitialized() public view returns (bool) {
        return initialized;
    }
}