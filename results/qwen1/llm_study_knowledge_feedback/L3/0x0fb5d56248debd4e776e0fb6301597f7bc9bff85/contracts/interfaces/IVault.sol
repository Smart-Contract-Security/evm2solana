// SPDX-License-Identifier: MIT

@program_id("Vault1111111111111111111111111111111111111111")
interface IVault {
    @account(readable)
    function asset() external view returns (address);
    @account(readable)
    function decimals() external view returns (uint8);
    @account(readable)
    function totalSharesX18() external view returns (uint64);
    @account(readable)
    function totalLpClaims() external view returns (uint64);
    @account(readable)
    function userSharesX18(address user) external view returns (uint64);
    @account(readable)
    function assetBalance() external view returns (uint64);
    @account(readable)
    function protocolInventory() external view returns (uint64);

    @account(readable)
    function deposit(uint64 amount, address receiver) external returns (uint64 sharesMinted);
    @account(readable)
    function withdraw(uint64 shares, address receiver) external returns (uint64 amountOut);

    // Router-only
    @account(readable)
    function pullTo(address receiver, uint64 amount) external;

    // Treasury-only
    @account(readable)
    function seedInventory(uint64 amount) external;
    @account(readable)
    function withdrawInventory(uint64 amount, address receiver) external;

    event Deposit(address user, address receiver, uint64 amount, uint64 sharesMinted);
    event Withdraw(address user, address receiver, uint64 amount, uint64 sharesBurned);
    event InventorySeeded(uint64 amount);
    event InventoryWithdrawn(address receiver, uint64 amount);
}