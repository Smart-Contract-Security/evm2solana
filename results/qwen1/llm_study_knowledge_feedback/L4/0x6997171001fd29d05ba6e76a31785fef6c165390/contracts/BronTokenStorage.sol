import {IBronToken} from "./interfaces/IBronToken.sol";

struct Checkpoint208 {
    uint64 fromSlot;
    uint256 value;
}

struct Trace208 {
    Checkpoint208[] checkpoints;
}

library Checkpoints {
    function push(Trace208 storage self, uint256 value) internal returns (uint256, uint256) {
        uint256 len = self.checkpoints.length;
        uint256 oldValue = 0;
        if (len > 0) {
            oldValue = self.checkpoints[len - 1].value;
        }
        self.checkpoints.push(Checkpoint208({fromSlot: uint64(block.number), value: value}));
        return (oldValue, value);
    }

    function latest(Trace208 storage self) internal view returns (uint256) {
        uint256 len = self.checkpoints.length;
        if (len == 0) {
            return 0;
        }
        return self.checkpoints[len - 1].value;
    }

    function length(Trace208 storage self) internal view returns (uint256) {
        return self.checkpoints.length;
    }
}

abstract contract BronTokenStorage is IBronToken {
    using Checkpoints for Trace208;

    // ------------------------------
    // Constants
    // ------------------------------

    uint64 public constant TOTAL_SUPPLY = 10_000_000_000 * 1e18;

    // ------------------------------
    // State variables
    // ------------------------------

    mapping(address => uint64) public lockedTokens;

    address public multisig;
    address public bronDao;

    address public oftContract;

    mapping(address => uint64) public loyaltyLockedTokens;
    address public loyaltyProgramContract;

    mapping(address => Trace208) internal votesCheckpoints;
    Trace208 internal totalCheckpoints;

    mapping(address => bool) public votesSynced;
}