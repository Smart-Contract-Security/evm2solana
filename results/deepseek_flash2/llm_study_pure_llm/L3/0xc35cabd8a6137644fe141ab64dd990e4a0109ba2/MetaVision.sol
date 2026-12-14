// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract MetaVision is ERC20, Ownable {
    
    bool public tradingOpen = false; 

    constructor() ERC20("MetaVision", "MV") Ownable(msg.sender) {
        _mint(msg.sender, 1000000000 * 10 ** decimals());
    }

    function openTrading() external onlyOwner {
        tradingOpen = true;
    }

    function _update(address from, address to, uint256 value) internal override {
        if (!tradingOpen) {
            require(from == owner() || to == owner(), "Prekyba dar neaktyvuota! (Anti-Sniper atmetimas)");
        }
        
        super._update(from, to, value);
    }
}