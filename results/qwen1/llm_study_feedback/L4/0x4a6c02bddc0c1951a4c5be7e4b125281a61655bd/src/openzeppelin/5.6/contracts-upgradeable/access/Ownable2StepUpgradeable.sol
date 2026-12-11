// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

@program_id("11111111111111111111111111111111")
abstract contract OwnableUpgradeable {
    @payer(payer)
    @account(addressData)
    constructor(address payer, address addressData) {}

    address private _owner;

    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    modifier onlyOwner() {
        _checkOwner();
        _;
    }

    modifier onlyInitializing() {
        _;
    }

    function __Ownable_init(address initialOwner) internal onlyInitializing {
        if (initialOwner == address(0)) {
            revert("OwnableInvalidOwner");
        }
        _transferOwnership(initialOwner);
    }

    function owner() public view virtual returns (address) {
        return _owner;
    }

    function _checkOwner() internal view virtual {
        if (tx.accounts[0].key != _owner) {
            revert("OwnableUnauthorizedAccount");
        }
    }

    function renounceOwnership() public virtual onlyOwner {
        _transferOwnership(address(0));
    }

    function transferOwnership(address newOwner) public virtual onlyOwner {
        if (newOwner == address(0)) {
            revert("OwnableInvalidOwner");
        }
        _transferOwnership(newOwner);
    }

    function _transferOwnership(address newOwner) internal virtual {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }
}

@program_id("11111111111111111111111111111111")
abstract contract Ownable2StepUpgradeable is OwnableUpgradeable {
    @payer(payer)
    @account(addressData)
    constructor(address payer, address addressData) OwnableUpgradeable(payer, addressData) {}

    address private _pendingOwner;

    event OwnershipTransferStarted(address indexed previousOwner, address indexed newOwner);

    function __Ownable2Step_init() internal onlyInitializing {
    }

    function __Ownable2Step_init_unchained() internal onlyInitializing {
    }

    /**
     * @dev Returns the address of the pending owner.
     */
    function pendingOwner() public view virtual returns (address) {
        return _pendingOwner;
    }

    /**
     * @dev Starts the ownership transfer of the contract to a new account. Replaces the pending transfer if there is one.
     * Can only be called by the current owner.
     *
     * Setting `newOwner` to the zero address is allowed; this can be used to cancel an initiated ownership transfer.
     */
    function transferOwnership(address newOwner) public virtual override onlyOwner {
        _pendingOwner = newOwner;
        emit OwnershipTransferStarted(owner(), newOwner);
    }

    /**
     * @dev Transfers ownership of the contract to a new account (`newOwner`) and deletes any pending owner.
     * Internal function without access restriction.
     */
    function _transferOwnership(address newOwner) internal virtual override {
        delete _pendingOwner;
        super._transferOwnership(newOwner);
    }

    /**
     * @dev The new owner accepts the ownership transfer.
     */
    function acceptOwnership() public virtual {
        address sender = tx.accounts[0].key;
        if (pendingOwner() != sender) {
            revert("OwnableUnauthorizedAccount");
        }
        _transferOwnership(sender);
    }
}