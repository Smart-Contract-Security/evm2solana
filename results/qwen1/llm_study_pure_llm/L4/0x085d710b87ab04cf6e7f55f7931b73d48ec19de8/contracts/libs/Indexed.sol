// SPDX-License-Identifier: MIT OR Apache-2.0
pragma solidity >=0.8.0;

@program_id("11111111111111111111111111111111")
contract Indexed {
    uint64 public deployedBlock;

    @payer(payer)
    constructor() {
        deployedBlock = block.slot;
    }
}