// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.0.0) (access/Ownable.sol)

import {AccountMeta, AccountInfo} from 'solana';

@program_id("Ownab1e1111111111111111111111111111111111")
abstract contract Ownable {
    address private _owner;

    event OwnershipTransferred(address previousOwner, address newOwner);

    @payer(payer)
    constructor(address initialOwner) {
        require(initialOwner != address(0), "invalid owner");
        _transferOwnership(initialOwner);
    }

    modifier onlyOwner() {
        _checkOwner();
        _;
    }

    function owner() public view virtual returns (address) {
        return _owner;
    }

    function _checkOwner() internal view virtual {
        require(owner() == tx.accounts.signer.key, "unauthorized");
    }

    /// @account(signer, signer, writable)
    function renounceOwnership() public virtual onlyOwner {
        _transferOwnership(address(0));
    }

    /// @account(signer, signer, writable)
    function transferOwnership(address newOwner) public virtual onlyOwner {
        require(newOwner != address(0), "invalid owner");
        _transferOwnership(newOwner);
    }

    function _transferOwnership(address newOwner) internal virtual {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }
}