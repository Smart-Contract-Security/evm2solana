// SPDX-License-Identifier: MIT

@program_id("VestingStream1111111111111111111111111")
interface IVestingStream {
    event Claimed(uint64 allocationId, address recipient, uint64 amount);
    event VestingInitialized(uint64 cliffEnd, uint64 vestingEnd, uint64 allocationCount);
    event RecipientAddressChanged(uint64 allocationId, address oldAddress, address newAddress);

    @mutableSigner(vestingData)
    function setInitializer(
        address _initializer,
        address _issuer
    ) external;

    @mutableSigner(vestingData)
    function initialize(
        address token,
        uint64 liquiditySeedTime,
        address[] calldata recipients,
        uint64[] calldata amounts
    ) external;

    @mutableSigner(vestingData)
    function claim(
        uint64 allocationId
    ) external;

    @mutableSigner(vestingData)
    function executeChangeRecipientAddress(
        uint64 allocationId,
        address newAddress
    ) external;

    function claimable(
        uint64 allocationId
    ) external view returns (uint64);

    function totalVested(
        uint64 allocationId
    ) external view returns (uint64);

    function allocationCount() external view returns (uint64);

    function cliffEnd() external view returns (uint64);

    function vestingEnd() external view returns (uint64);

    function issuer() external view returns (address);
}