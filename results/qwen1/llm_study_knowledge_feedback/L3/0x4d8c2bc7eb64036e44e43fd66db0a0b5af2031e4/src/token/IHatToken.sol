interface IHatToken {
    function totalSupply() external view returns (uint64);
    function balanceOf(address account) external view returns (uint64);
    function transfer(address to, uint64 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint64);
    function approve(address spender, uint64 amount) external returns (bool);
    function transferFrom(address from, address to, uint64 amount) external returns (bool);

    function mintEmission(address to, uint64 amount) external;
    function mintBurnToMint(address to, uint64 amount) external;
    function burn(uint64 amount) external;
    function burnFrom(address from, uint64 amount) external;
}