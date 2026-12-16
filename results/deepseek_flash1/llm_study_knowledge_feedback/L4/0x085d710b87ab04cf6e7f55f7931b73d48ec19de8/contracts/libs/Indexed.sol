// SPDX-License-Identifier: MIT OR Apache-2.0

contract Indexed {
    uint64 public immutable deployedBlock;

    constructor() {
        deployedBlock = block.number;
    }
}