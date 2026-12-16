// SPDX-License-Identifier: MIT OR Apache-2.0

struct Quote {
    address token;
    uint64 amount;
}

interface ITokenFee {
    @account(readable)
    function quoteTransferRemote(
        uint32 _destination,
        bytes32 _recipient,
        uint64 _amount
    ) external view returns (Quote[] memory quotes);
}

interface ITokenBridge is ITokenFee {
    @account(readable)
    function transferRemote(
        uint32 _destination,
        bytes32 _recipient,
        uint64 _amount
    ) external returns (bytes32);
}