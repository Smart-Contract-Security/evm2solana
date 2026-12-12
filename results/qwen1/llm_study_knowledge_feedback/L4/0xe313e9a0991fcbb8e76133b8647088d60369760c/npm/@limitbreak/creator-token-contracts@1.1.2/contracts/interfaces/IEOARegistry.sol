interface IEOARegistry {
    function supportsInterface(bytes4 interfaceId) external view returns (bool);
    function isVerifiedEOA(address account) external view returns (bool);
}