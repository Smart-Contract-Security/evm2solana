//SPDX-License-Identifier: CC-BY-NC-ND-4.0
pragma solidity ^0.8.22;

abstract contract TermContractsPausable {

    modifier whileTermContractsNotPaused(address controller) {
        // The controller address is passed as an account parameter
        // This modifier is a placeholder - the actual pause check must be done
        // in the calling function with the appropriate account annotations
        _;
    }

}