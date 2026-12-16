interface IERC6372 {
    function clock() external view returns (uint64);
    function CLOCK_MODE() external view returns (string memory);
}

interface IVotes {
    function getVotes(address account) external view returns (uint64);
    function getPastVotes(address account, uint64 timepoint) external view returns (uint64);
    function getPastTotalSupply(uint64 timepoint) external view returns (uint64);
    function delegates(address account) external view returns (address);
    function delegate(address delegatee) external;
}

interface IERC5805 is IERC6372, IVotes {}