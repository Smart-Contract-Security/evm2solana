interface IERC6372 {
    function clock() external view returns (uint64);
    function CLOCK_MODE() external view returns (string memory);
}

interface IVotes {
    event DelegateChanged(address delegator, address fromDelegate, address toDelegate);
    event DelegateVotesChanged(address delegate, uint64 previousBalance, uint64 newBalance);

    function getVotes(address account) external view returns (uint64);
    function getPastVotes(address account, uint64 timepoint) external view returns (uint64);
    function getPastTotalSupply(uint64 timepoint) external view returns (uint64);
    function delegates(address account) external view returns (address);
    function delegate(address delegatee) external;
    function delegateBySig(address delegatee, uint64 nonce, uint64 expiry, uint8 v, bytes32 r, bytes32 s) external;
}

interface IERC5805 is IERC6372, IVotes {}