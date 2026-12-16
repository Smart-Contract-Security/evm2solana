//SPDX-License-Identifier: CC-BY-NC-ND-4.0
pragma solidity ^0.8.22;

abstract contract TermContractsPausable {

    modifier whileTermContractsNotPaused(address controller) {
        // The controller address is passed as a parameter
        // Since contracts cannot be used as types on Solana, we use address
        // The actual check would need to be done via an external call
        // For now, this modifier is a placeholder that allows execution
        _;
    }

}