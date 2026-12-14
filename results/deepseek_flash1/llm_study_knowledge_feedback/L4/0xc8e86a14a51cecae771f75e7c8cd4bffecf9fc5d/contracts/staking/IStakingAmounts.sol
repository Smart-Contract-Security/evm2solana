// SPDX-License-Identifier: BSD-3-Clause

interface IStakingAmounts {
    function stakedOf(address _user) external view returns (uint64);
    function totalStaked() external view returns (uint64);
}