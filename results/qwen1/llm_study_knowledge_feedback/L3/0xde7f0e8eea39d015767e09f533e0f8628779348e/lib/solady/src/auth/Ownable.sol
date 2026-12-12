import 'solana';

@program_id("Ownab1eProgram111111111111111111111111111")
contract Ownable {
    address private _owner;
    mapping(address => uint64) private _handoverExpiry;

    event OwnershipTransferred(address oldOwner, address newOwner);
    event OwnershipHandoverRequested(address pendingOwner);
    event OwnershipHandoverCanceled(address pendingOwner);

    function _guardInitializeOwner() internal pure virtual returns (bool guard) {}

    function _initializeOwner(address newOwner) internal virtual {
        if (_guardInitializeOwner()) {
            require(_owner == address(0));
        }
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }

    function _setOwner(address newOwner) internal virtual {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }

    @mutableSigner(signer)
    function _checkOwner() internal view virtual {
        require(tx.accounts.signer.key == _owner);
    }

    function _ownershipHandoverValidFor() internal pure virtual returns (uint64) {
        return 48 * 3600;
    }

    @mutableSigner(signer)
    function transferOwnership(address newOwner) external virtual onlyOwner {
        require(newOwner != address(0));
        _setOwner(newOwner);
    }

    @mutableSigner(signer)
    function renounceOwnership() external virtual onlyOwner {
        _setOwner(address(0));
    }

    @mutableSigner(caller)
    function requestOwnershipHandover() external virtual {
        address callerKey = tx.accounts.caller.key;
        _handoverExpiry[callerKey] = uint64(block.timestamp) + _ownershipHandoverValidFor();
        emit OwnershipHandoverRequested(callerKey);
    }

    @mutableSigner(caller)
    function cancelOwnershipHandover() external virtual {
        address callerKey = tx.accounts.caller.key;
        _handoverExpiry[callerKey] = 0;
        emit OwnershipHandoverCanceled(callerKey);
    }

    @mutableSigner(signer)
    function completeOwnershipHandover(address pendingOwner) external virtual onlyOwner {
        require(_handoverExpiry[pendingOwner] > uint64(block.timestamp));
        _handoverExpiry[pendingOwner] = 0;
        _setOwner(pendingOwner);
    }

    function owner() public view virtual returns (address result) {
        return _owner;
    }

    function ownershipHandoverExpiresAt(address pendingOwner)
        public
        view
        virtual
        returns (uint64 result)
    {
        return _handoverExpiry[pendingOwner];
    }

    modifier onlyOwner() virtual {
        _checkOwner();
        _;
    }
}