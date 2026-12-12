// SPDX-License-Identifier: MIT

@program_id("EscrowProgram1111111111111111111111111111111")
interface IEscrow {
    enum EscrowStatuses {
        Launched,
        Pending,
        Partial,
        Paid,
        Complete,
        Cancelled,
        ToCancel
    }

    @account(escrowData)
    function status() external view returns (EscrowStatuses);

    @mutableSigner(reputationOracle)
    @mutableSigner(recordingOracle)
    @mutableSigner(exchangeOracle)
    @mutableSigner(escrowData)
    function setup(
        address _reputationOracle,
        address _recordingOracle,
        address _exchangeOracle,
        string calldata _manifest,
        string calldata _manifestHash
    ) external;

    @mutableSigner(escrowData)
    function requestCancellation() external;

    @mutableSigner(token)
    @mutableSigner(escrowData)
    function withdraw(address _token) external;

    @mutableSigner(escrowData)
    function complete() external;

    @mutableSigner(escrowData)
    function cancel() external;

    @mutableSigner(escrowData)
    function storeResults(string calldata _url, string calldata _hash) external;

    @mutableSigner(escrowData)
    function storeResults(
        string calldata _url,
        string calldata _hash,
        uint64 _fundsToReserve
    ) external;

    @mutableSigner(escrowData)
    function bulkPayOut(
        address[] calldata _recipients,
        uint64[] calldata _amounts,
        string calldata _url,
        string calldata _hash,
        uint64 _txId,
        bool forceComplete
    ) external;

    @mutableSigner(escrowData)
    function bulkPayOut(
        address[] calldata _recipients,
        uint64[] calldata _amounts,
        string calldata _url,
        string calldata _hash,
        string calldata _payoutId,
        bool forceComplete
    ) external;
}