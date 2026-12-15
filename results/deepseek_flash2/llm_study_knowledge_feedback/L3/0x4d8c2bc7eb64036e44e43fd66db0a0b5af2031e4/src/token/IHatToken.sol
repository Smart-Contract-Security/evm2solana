// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

/// @title IHatToken
/// @notice $HAT ERC-20 — read interface + the two restricted mint paths.
///
/// Mint authority (whitepaper §07):
///   - Emitter (PrizeVault) for per-stage emissions
///   - HatCard for burn-to-mint
/// Burn is open to holders and to the swap-fee hook.
interface IHatToken {
    // ERC-20 read functions
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);

    // ERC-20 events
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    // Restricted mint paths
    function mintEmission(address to, uint256 amount) external;
    function mintBurnToMint(address to, uint256 amount) external;
    function burn(uint256 amount) external;
    function burnFrom(address from, uint256 amount) external;
}