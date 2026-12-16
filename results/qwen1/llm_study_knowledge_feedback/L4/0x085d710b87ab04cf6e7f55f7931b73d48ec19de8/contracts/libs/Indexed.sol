// SPDX-License-Identifier: MIT OR Apache-2.0

import 'solana';

@program_id("IndexedProgram111111111111111111111111111111111")
contract Indexed {
    uint64 public deployedBlock;

    @payer(payer)
    @space(8)
    constructor(@signer address payer) {
        deployedBlock = uint64(block.number);
    }
}