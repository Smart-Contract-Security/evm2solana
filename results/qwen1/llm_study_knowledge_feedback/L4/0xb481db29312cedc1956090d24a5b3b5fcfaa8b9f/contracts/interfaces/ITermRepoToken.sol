//SPDX-License-Identifier: CC-BY-NC-ND-4.0

interface ITermRepoToken {
    function redemptionValue() external view returns (uint64);

    function totalRedemptionValue() external view returns (uint64);

    function burn(address account, uint64 amount) external;

    function burnAndReturnValue(
        address account,
        uint64 amount
    ) external returns (uint64);

    function mintRedemptionValue(
        address account,
        uint64 redemptionAmount
    ) external returns (uint64);

    function mintTokens(
        address account,
        uint64 numTokens
    ) external returns (uint64);

    function decrementMintExposureCap(uint64 supplyMinted) external;
}