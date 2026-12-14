// SPDX-License-Identifier: MIT

abstract contract ConstructorInitializable {
    modifier onlyConstructor() {
        if (address(this).code.length != 0) {
            revert();
        }
        _;
    }
}