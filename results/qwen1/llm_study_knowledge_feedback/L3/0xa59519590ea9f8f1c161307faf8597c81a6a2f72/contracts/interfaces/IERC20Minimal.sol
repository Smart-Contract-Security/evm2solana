// SPDX-License-Identifier: MIT

@program_id("TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA")
interface IERC20Minimal {
    @account(readable)
    function balanceOf(address account) external view returns (uint64);

    @account(readable)
    function allowance(address owner, address spender) external view returns (uint64);

    @account(writable)
    function approve(address spender, uint64 amount) external returns (bool);

    @account(writable)
    function transfer(address to, uint64 amount) external returns (bool);

    @account(writable)
    function transferFrom(address from, address to, uint64 amount) external returns (bool);
}