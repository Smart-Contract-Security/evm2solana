abstract contract ERC20Votes {
    struct Checkpoint {
        uint32 fromBlock;
        uint64 votes;
    }

    bytes32 private constant _DELEGATION_TYPEHASH =
        sha256("Delegation(address delegatee,uint256 nonce,uint256 expiry)");

    mapping(address => address) private _delegates;
    mapping(address => Checkpoint[]) private _checkpoints;
    Checkpoint[] private _totalSupplyCheckpoints;

    event DelegateChanged(address delegator, address fromDelegate, address toDelegate);
    event DelegateVotesChanged(address delegate, uint64 previousBalance, uint64 newBalance);

    function clock() public view virtual returns (uint48) {
        return uint48(block.number);
    }

    function CLOCK_MODE() public view virtual returns (string memory) {
        require(clock() == block.number);
        return "mode=blocknumber&from=default";
    }

    function checkpoints(address account, uint32 pos) public view virtual returns (Checkpoint memory) {
        return _checkpoints[account][pos];
    }

    function numCheckpoints(address account) public view virtual returns (uint32) {
        return uint32(_checkpoints[account].length);
    }

    function delegates(address account) public view virtual returns (address) {
        return _delegates[account];
    }

    function getVotes(address account) public view virtual returns (uint64) {
        uint64 pos = uint64(_checkpoints[account].length);
        unchecked {
            return pos == 0 ? 0 : _checkpoints[account][pos - 1].votes;
        }
    }

    function getPastVotes(address account, uint64 timepoint) public view virtual returns (uint64) {
        require(timepoint < clock());
        return _checkpointsLookup(_checkpoints[account], timepoint);
    }

    function getPastTotalSupply(uint64 timepoint) public view virtual returns (uint64) {
        require(timepoint < clock());
        return _checkpointsLookup(_totalSupplyCheckpoints, timepoint);
    }

    function _sqrt(uint64 x) private pure returns (uint64 y) {
        if (x == 0) return 0;
        uint64 z = x;
        y = x;
        while (z < y) {
            y = z;
            z = (x / z + z) / 2;
        }
    }

    function _average(uint64 a, uint64 b) private pure returns (uint64) {
        return (a & b) + ((a ^ b) >> 1);
    }

    function _checkpointsLookup(Checkpoint[] storage ckpts, uint64 timepoint) private view returns (uint64) {
        uint64 length = uint64(ckpts.length);

        uint64 low = 0;
        uint64 high = length;

        if (length > 5) {
            uint64 mid = length - uint64(_sqrt(length));
            if (_unsafeAccess(ckpts, mid).fromBlock > timepoint) {
                high = mid;
            } else {
                low = mid + 1;
            }
        }

        while (low < high) {
            uint64 mid = _average(low, high);
            if (_unsafeAccess(ckpts, mid).fromBlock > timepoint) {
                high = mid;
            } else {
                low = mid + 1;
            }
        }

        unchecked {
            return high == 0 ? 0 : _unsafeAccess(ckpts, high - 1).votes;
        }
    }

    function delegate(address delegator, address delegatee) external virtual {
        _delegate(delegator, delegatee);
    }

    function _maxSupply() internal view virtual returns (uint64) {
        return type(uint64).max;
    }

    function _mint(address account, uint64 amount) internal virtual {
        require(totalSupply() <= _maxSupply());
        _writeCheckpoint(_totalSupplyCheckpoints, _add, amount);
    }

    function _burn(address account, uint64 amount) internal virtual {
        _writeCheckpoint(_totalSupplyCheckpoints, _subtract, amount);
    }

    function _afterTokenTransfer(address from, address to, uint64 amount) internal virtual {
        _moveVotingPower(delegates(from), delegates(to), amount);
    }

    function _delegate(address delegator, address delegatee) internal virtual {
        address currentDelegate = delegates(delegator);
        uint64 delegatorBalance = balanceOf(delegator);
        _delegates[delegator] = delegatee;

        emit DelegateChanged(delegator, currentDelegate, delegatee);

        _moveVotingPower(currentDelegate, delegatee, delegatorBalance);
    }

    function _moveVotingPower(address src, address dst, uint64 amount) private {
        if (src != dst && amount > 0) {
            if (src != address(0)) {
                (uint64 oldWeight, uint64 newWeight) = _writeCheckpoint(_checkpoints[src], _subtract, amount);
                emit DelegateVotesChanged(src, oldWeight, newWeight);
            }

            if (dst != address(0)) {
                (uint64 oldWeight, uint64 newWeight) = _writeCheckpoint(_checkpoints[dst], _add, amount);
                emit DelegateVotesChanged(dst, oldWeight, newWeight);
            }
        }
    }

    function _writeCheckpoint(
        Checkpoint[] storage ckpts,
        function(uint64, uint64) pure returns (uint64) op,
        uint64 delta
    ) private returns (uint64 oldWeight, uint64 newWeight) {
        uint64 pos = uint64(ckpts.length);

        unchecked {
            Checkpoint memory oldCkpt = pos == 0 ? Checkpoint(0, 0) : _unsafeAccess(ckpts, pos - 1);

            oldWeight = oldCkpt.votes;
            newWeight = op(oldWeight, delta);

            if (pos > 0 && oldCkpt.fromBlock == clock()) {
                _unsafeAccess(ckpts, pos - 1).votes = newWeight;
            } else {
                ckpts.push(Checkpoint({fromBlock: uint32(clock()), votes: newWeight}));
            }
        }
    }

    function _add(uint64 a, uint64 b) private pure returns (uint64) {
        return a + b;
    }

    function _subtract(uint64 a, uint64 b) private pure returns (uint64) {
        return a - b;
    }

    function _unsafeAccess(Checkpoint[] storage ckpts, uint64 pos) private pure returns (Checkpoint storage result) {
        return ckpts[pos];
    }

    function totalSupply() internal view virtual override returns (uint64);
    function balanceOf(address account) internal view virtual override returns (uint64);
}