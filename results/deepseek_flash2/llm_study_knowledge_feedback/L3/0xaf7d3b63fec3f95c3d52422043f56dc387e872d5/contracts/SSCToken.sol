// SPDX-License-Identifier: MIT

import "solana";

@program_id("SSCToken1111111111111111111111111111111111")
contract SSCToken {
    // Token metadata
    string public name = "Super System Chain";
    string public symbol = "SSC";
    uint8 public decimals = 18;

    // Total supply
    uint256 public totalSupply;

    // Maximum supply: 8 billion tokens with 18 decimals
    uint256 public constant MAX_SUPPLY = 8_000_000_000 * 10**18;

    // Balances mapping
    mapping(address => uint256) public balanceOf;

    // Allowances mapping: owner => spender => amount
    mapping(address => mapping(address => uint256)) public allowance;

    // Events
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event TokensBurned(address indexed from, uint256 amount);

    // Constructor equivalent - initialize the token
    constructor(@payer payer: address, @space space: u64, @seed seed: string) {
        // Mint all tokens to the payer (deployer)
        _mint(payer, MAX_SUPPLY);
    }

    // Transfer tokens
    function transfer(@mutableSigner from: address, @account to: address, amount: uint256) external {
        require(to != address(0), "ERC20: transfer to the zero address");
        require(balanceOf[from] >= amount, "ERC20: transfer amount exceeds balance");

        balanceOf[from] -= amount;
        balanceOf[to] += amount;

        emit Transfer(from, to, amount);
    }

    // Transfer tokens from an approved spender
    function transferFrom(
        @mutableSigner spender: address,
        @account from: address,
        @account to: address,
        amount: uint256
    ) external {
        require(to != address(0), "ERC20: transfer to the zero address");
        require(balanceOf[from] >= amount, "ERC20: transfer amount exceeds balance");
        require(allowance[from][spender] >= amount, "ERC20: transfer amount exceeds allowance");

        allowance[from][spender] -= amount;
        balanceOf[from] -= amount;
        balanceOf[to] += amount;

        emit Transfer(from, to, amount);
    }

    // Approve a spender
    function approve(@mutableSigner owner: address, @account spender: address, amount: uint256) external {
        require(spender != address(0), "ERC20: approve to the zero address");

        allowance[owner][spender] = amount;
        emit Approval(owner, spender, amount);
    }

    // Burn tokens
    function burn(@mutableSigner from: address, amount: uint256) external {
        require(balanceOf[from] >= amount, "ERC20: burn amount exceeds balance");

        balanceOf[from] -= amount;
        totalSupply -= amount;

        emit Transfer(from, address(0), amount);
        emit TokensBurned(from, amount);
    }

    // Internal mint function
    function _mint(address to, uint256 amount) internal {
        require(to != address(0), "ERC20: mint to the zero address");
        require(totalSupply + amount <= MAX_SUPPLY, "ERC20: mint exceeds max supply");

        totalSupply += amount;
        balanceOf[to] += amount;

        emit Transfer(address(0), to, amount);
    }
}