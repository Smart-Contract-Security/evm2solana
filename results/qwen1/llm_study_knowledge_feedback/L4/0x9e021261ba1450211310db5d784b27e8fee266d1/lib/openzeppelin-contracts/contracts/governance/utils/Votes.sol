contract Votes {
    bytes32 private constant DELEGATION_TYPEHASH =
        keccak256("Delegation(address delegatee,uint256 nonce,uint256 expiry)");

    mapping(address => address) private _delegatee;

    struct Checkpoint208 {
        uint48 fromTimepoint;
        uint208 value;
    }

    struct Trace208 {
        Checkpoint208[] checkpoints;
    }

    mapping(address => Trace208) private _delegateCheckpoints;

    Trace208 private _totalCheckpoints;

    mapping(address => uint64) private _nonces;

    event DelegateChanged(address delegator, address fromDelegate, address toDelegate);
    event DelegateVotesChanged(address delegate, uint256 previousBalance, uint256 newBalance);

    function clock() public view virtual returns (uint48) {
        return uint48(block.number);
    }

    function CLOCK_MODE() public view virtual returns (string memory) {
        if (clock() != uint48(block.number)) {
            revert();
        }
        return "mode=blocknumber&from=default";
    }

    function _validateTimepoint(uint256 timepoint) internal view returns (uint48) {
        uint48 currentTimepoint = clock();
        if (timepoint >= currentTimepoint) revert();
        return uint48(timepoint);
    }

    function getVotes(address account) public view virtual returns (uint256) {
        return _latest(_delegateCheckpoints[account]);
    }

    function getPastVotes(address account, uint256 timepoint) public view virtual returns (uint256) {
        return _upperLookupRecent(_delegateCheckpoints[account], _validateTimepoint(timepoint));
    }

    function getPastTotalSupply(uint256 timepoint) public view virtual returns (uint256) {
        return _upperLookupRecent(_totalCheckpoints, _validateTimepoint(timepoint));
    }

    function _getTotalSupply() internal view virtual returns (uint256) {
        return _latest(_totalCheckpoints);
    }

    function delegates(address account) public view virtual returns (address) {
        return _delegatee[account];
    }

    /// @mutableSigner(account)
    function delegate(address delegatee, address account) public virtual {
        _delegate(account, delegatee);
    }

    function delegateBySig(
        address delegatee,
        uint256 nonce,
        uint256 expiry,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) public virtual {
        revert();
    }

    function _delegate(address account, address delegatee) internal virtual {
        address oldDelegate = delegates(account);
        _delegatee[account] = delegatee;

        emit DelegateChanged(account, oldDelegate, delegatee);
        _moveDelegateVotes(oldDelegate, delegatee, _getVotingUnits(account));
    }

    function _transferVotingUnits(address from, address to, uint256 amount) internal virtual {
        if (from == address(0)) {
            _push(_totalCheckpoints, _add, uint208(amount));
        }
        if (to == address(0)) {
            _push(_totalCheckpoints, _subtract, uint208(amount));
        }
        _moveDelegateVotes(delegates(from), delegates(to), amount);
    }

    function _moveDelegateVotes(address from, address to, uint256 amount) internal virtual {
        if (from != to && amount > 0) {
            if (from != address(0)) {
                (uint256 oldValue, uint256 newValue) = _push(
                    _delegateCheckpoints[from],
                    _subtract,
                    uint208(amount)
                );
                emit DelegateVotesChanged(from, oldValue, newValue);
            }
            if (to != address(0)) {
                (uint256 oldValue, uint256 newValue) = _push(
                    _delegateCheckpoints[to],
                    _add,
                    uint208(amount)
                );
                emit DelegateVotesChanged(to, oldValue, newValue);
            }
        }
    }

    function _numCheckpoints(address account) internal view virtual returns (uint32) {
        return uint32(_delegateCheckpoints[account].checkpoints.length);
    }

    function _checkpoints(
        address account,
        uint32 pos
    ) internal view virtual returns (Checkpoint208 memory) {
        return _delegateCheckpoints[account].checkpoints[pos];
    }

    function _push(
        Trace208 storage store,
        function(uint208, uint208) pure returns (uint208) op,
        uint208 delta
    ) private returns (uint208 oldValue, uint208 newValue) {
        oldValue = _latest(store);
        newValue = op(oldValue, delta);
        uint48 currentClock = clock();
        uint256 len = store.checkpoints.length;
        if (len > 0 && store.checkpoints[len - 1].fromTimepoint == currentClock) {
            store.checkpoints[len - 1].value = newValue;
        } else {
            store.checkpoints.push(Checkpoint208({fromTimepoint: currentClock, value: newValue}));
        }
    }

    function _add(uint208 a, uint208 b) private pure returns (uint208) {
        return a + b;
    }

    function _subtract(uint208 a, uint208 b) private pure returns (uint208) {
        return a - b;
    }

    function _latest(Trace208 storage store) private view returns (uint208) {
        uint256 len = store.checkpoints.length;
        if (len == 0) {
            return 0;
        }
        return store.checkpoints[len - 1].value;
    }

    function _upperLookupRecent(Trace208 storage store, uint48 timepoint) private view returns (uint208) {
        uint256 len = store.checkpoints.length;
        if (len == 0) {
            return 0;
        }
        for (uint256 i = len; i > 0; i--) {
            if (store.checkpoints[i - 1].fromTimepoint <= timepoint) {
                return store.checkpoints[i - 1].value;
            }
        }
        return 0;
    }

    function _useCheckedNonce(address signer, uint256 nonce) internal {
        if (_nonces[signer] != nonce) revert();
        _nonces[signer]++;
    }

    function _getVotingUnits(address) internal view virtual returns (uint256);
}