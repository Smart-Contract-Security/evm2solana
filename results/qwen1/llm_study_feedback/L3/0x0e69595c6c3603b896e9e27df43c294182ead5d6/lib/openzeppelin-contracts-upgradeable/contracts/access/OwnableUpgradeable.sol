// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

@program_id("11111111111111111111111111111111")
abstract contract OwnableUpgradeable {
    address private _owner;
    bool private _initialized;

    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    modifier onlyInitializing() {
        require(!_initialized, "Already initialized");
        _;
    }

    function __Ownable_init(address initialOwner) internal onlyInitializing {
        __Ownable_init_unchained(initialOwner);
    }

    function __Ownable_init_unchained(address initialOwner) internal onlyInitializing {
        require(initialOwner != address(0), "OwnableInvalidOwner");
        _transferOwnership(initialOwner);
        _initialized = true;
    }

    modifier onlyOwner() {
        _checkOwner();
        _;
    }

    function owner() public view virtual returns (address) {
        return _owner;
    }

    function _msgSender() internal view virtual returns (address) {
        return tx.accounts[0].key;
    }

    function _checkOwner() internal view virtual {
        require(owner() == _msgSender(), "OwnableUnauthorizedAccount");
    }

    function renounceOwnership() public virtual onlyOwner {
        _transferOwnership(address(0));
    }

    function transferOwnership(address newOwner) public virtual onlyOwner {
        require(newOwner != address(0), "OwnableInvalidOwner");
        _transferOwnership(newOwner);
    }

    function _transferOwnership(address newOwner) internal virtual {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }
}