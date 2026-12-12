// SPDX-License-Identifier: MIT

@program_id("Token11111111111111111111111111111111111111")
interface IERC20 {
    function totalSupply() external view returns (uint64);

    function balanceOf(address account) external view returns (uint64);

    @account(recipient, writable=false, signer=false)
    function transfer(address recipient, uint64 amount) external returns (bool);

    function allowance(address owner, address spender) external view returns (uint64);

    @account(spender, writable=false, signer=false)
    function approve(address spender, uint64 amount) external returns (bool);

    @account(sender, writable=true, signer=true)
    @account(recipient, writable=true, signer=false)
    function transferFrom(address sender, address recipient, uint64 amount) external returns (bool);

    event Transfer(address from, address to, uint64 value);

    event Approval(address owner, address spender, uint64 value);
}