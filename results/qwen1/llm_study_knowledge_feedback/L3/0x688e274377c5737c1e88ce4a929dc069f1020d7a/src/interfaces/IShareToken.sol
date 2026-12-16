interface IShareToken {
    event VaultAdded(address asset, address vault);
    event VaultRemoved(address asset, address vault);

    function mint(address to, uint64 amount) external;
    function burn(address from, uint64 amount) external;
    function addVault(address asset, address vault_) external;
    function removeVault(address asset) external;
    function vault(address asset) external view returns (address);
    function asset(address vault_) external view returns (address);
    function isVault(address vault_) external view returns (bool);
}