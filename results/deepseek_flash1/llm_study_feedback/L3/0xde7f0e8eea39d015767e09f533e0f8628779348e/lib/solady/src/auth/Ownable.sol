// SPDX-License-Identifier: MIT
pragma solidity ^0.8.4;

/// @notice Simple single owner authorization mixin.
/// @author Solady (https://github.com/vectorized/solady/blob/main/src/auth/Ownable.sol)
///
/// @dev Note:
/// This implementation does NOT auto-initialize the owner to `msg.sender`.
/// You MUST call the `_initializeOwner` in the constructor / initializer.
///
/// While the ownable portion follows
/// [EIP-173](https://eips.ethereum.org/EIPS/eip-173) for compatibility,
/// the nomenclature for the 2-step ownership handover may be unique to this codebase.
abstract contract Ownable {
    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                       CUSTOM ERRORS                        */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev The caller is not authorized to call the function.
    error Unauthorized();

    /// @dev The `newOwner` cannot be the zero address.
    error NewOwnerIsZeroAddress();

    /// @dev The `pendingOwner` does not have a valid handover request.
    error NoHandoverRequest();

    /// @dev Cannot double-initialize.
    error AlreadyInitialized();

    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                           EVENTS                           */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev The ownership is transferred from `oldOwner` to `newOwner`.
    /// This event is intentionally kept the same as OpenZeppelin's Ownable to be
    /// compatible with indexers and [EIP-173](https://eips.ethereum.org/EIPS/eip-173),
    /// despite it not being as lightweight as a single argument event.
    event OwnershipTransferred(address indexed oldOwner, address indexed newOwner);

    /// @dev An ownership handover to `pendingOwner` has been requested.
    event OwnershipHandoverRequested(address indexed pendingOwner);

    /// @dev The ownership handover to `pendingOwner` has been canceled.
    event OwnershipHandoverCanceled(address indexed pendingOwner);

    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                          STORAGE                           */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev The owner address.
    address private _owner;

    /// @dev The pending owner address for two-step ownership handover.
    address private _pendingOwner;

    /// @dev The expiry timestamp of the two-step ownership handover.
    uint256 private _handoverExpiry;

    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                     INTERNAL FUNCTIONS                     */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev Override to return true to make `_initializeOwner` prevent double-initialization.
    function _guardInitializeOwner() internal pure virtual returns (bool guard) {}

    /// @dev Initializes the owner directly without authorization guard.
    /// This function must be called upon initialization,
    /// regardless of whether the contract is upgradeable or not.
    /// This is to enable generalization to both regular and upgradeable contracts,
    /// and to save gas in case the initial owner is not the caller.
    /// For performance reasons, this function will not check if there
    /// is an existing owner.
    function _initializeOwner(address newOwner) internal virtual {
        if (_guardInitializeOwner()) {
            if (owner() != address(0)) {
                revert("AlreadyInitialized");
            }
            _setOwner(newOwner);
        } else {
            _setOwner(newOwner);
        }
    }

    /// @dev Sets the owner directly without authorization guard.
    function _setOwner(address newOwner) internal virtual {
        address oldOwner = owner();
        emit OwnershipTransferred(oldOwner, newOwner);
        _owner = newOwner;
    }

    /// @dev Returns the address of the current owner.
    function owner() public view virtual returns (address) {
        return _owner;
    }

    /// @dev Throws if the sender is not the owner.
    function _checkOwner() internal view virtual {
        if (tx.origin != owner()) {
            revert("Unauthorized");
        }
    }

    /// @dev Returns the pending owner address.
    function pendingOwner() public view virtual returns (address) {
        return _pendingOwner;
    }

    /// @dev Returns the handover expiry timestamp.
    function handoverExpiry() public view virtual returns (uint256) {
        return _handoverExpiry;
    }

    /// @dev Sets the pending owner address and handover expiry.
    function _setPendingOwner(address newPendingOwner, uint256 expiry) internal virtual {
        _pendingOwner = newPendingOwner;
        _handoverExpiry = expiry;
    }

    /// @dev Clears the pending owner and handover expiry.
    function _clearPendingOwner() internal virtual {
        _pendingOwner = address(0);
        _handoverExpiry = 0;
    }

    /// @dev Transfers ownership to the pending owner if the handover is valid.
    function _acceptOwnership() internal virtual {
        if (tx.origin != pendingOwner()) {
            revert("Unauthorized");
        }
        if (block.timestamp > handoverExpiry()) {
            revert("NoHandoverRequest");
        }
        _setOwner(tx.origin);
        _clearPendingOwner();
    }

    /// @dev Requests an ownership handover to the caller.
    function _requestOwnershipHandover() internal virtual {
        _setPendingOwner(tx.origin, block.timestamp + 1 days);
        emit OwnershipHandoverRequested(tx.origin);
    }

    /// @dev Cancels the ownership handover.
    function _cancelOwnershipHandover() internal virtual {
        if (tx.origin != pendingOwner()) {
            revert("Unauthorized");
        }
        _clearPendingOwner();
        emit OwnershipHandoverCanceled(tx.origin);
    }

    /// @dev Renounces ownership by setting the owner to the zero address.
    function _renounceOwnership() internal virtual {
        _setOwner(address(0));
    }

    /// @dev Transfers ownership to a new owner.
    function _transferOwnership(address newOwner) internal virtual {
        if (newOwner == address(0)) {
            revert("NewOwnerIsZeroAddress");
        }
        _setOwner(newOwner);
    }
}