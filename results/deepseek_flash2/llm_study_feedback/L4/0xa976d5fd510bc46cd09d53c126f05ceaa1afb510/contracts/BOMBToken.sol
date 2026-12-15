// SPDX-License-Identifier: Apache-2.0.
pragma solidity ^0.8.16;

import "solana/contracts/token/ERC20.sol";
import "solana/contracts/access/AccessControl.sol";

string constant NAME = "Bombie";
string constant SYMBOL = "BOMB";

contract BOMBToken is ERC20, AccessControl {
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
    bytes32 public constant BURNER_ROLE = keccak256("BURNER_ROLE");
    uint256 public constant MAX_SUPPLY = 10_000_000_000 * 1e18;

    constructor() ERC20(NAME, SYMBOL) {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(MINTER_ROLE, msg.sender);
        _grantRole(BURNER_ROLE, msg.sender);
    }

    function mint(address to, uint256 amount) public onlyRole(MINTER_ROLE) {
        require(totalSupply() + amount <= MAX_SUPPLY, "BOMB: max supply exceeded");
        _mint(to, amount);
    }

    function burn(uint256 amount) public onlyRole(BURNER_ROLE) {
        _burn(msg.sender, amount);
    }
}