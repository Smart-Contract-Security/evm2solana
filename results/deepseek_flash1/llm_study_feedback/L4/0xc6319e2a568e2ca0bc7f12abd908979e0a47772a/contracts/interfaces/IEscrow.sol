// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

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

    function status() external view returns (EscrowStatuses);

    function setup(
        address _reputationOracle,
        address _recordingOracle,
        address _exchangeOracle,
        string memory _manifest,
        string memory _manifestHash
    ) external;

    function requestCancellation() external;

    function withdraw(address _token) external;

    function complete() external;

    function cancel() external;

    function storeResults(string memory _url, string memory _hash) external;

    function storeResults(
        string memory _url,
        string memory _hash,
        uint256 _fundsToReserve
    ) external;

    function bulkPayOut(
        address[] memory _recipients,
        uint256[] memory _amounts,
        string memory _url,
        string memory _hash,
        uint256 _txId,
        bool forceComplete
    ) external;

    function bulkPayOut(
        address[] memory _recipients,
        uint256[] memory _amounts,
        string memory _url,
        string memory _hash,
        string memory _payoutId,
        bool forceComplete
    ) external;
}