// SPDX-License-Identifier: NO LICENSE

pragma solidity ^0.8.0;

@program_id("Woo1fGen2ProgramIDXXXXXXXXXXXXXXXXXXXXXXXXX")
interface IWoolfGen2 {
    @account(0)
    function mint(address recipient) external;
    @account(0)
    function migrate(address[] calldata _recipient, uint256[] calldata _tokenIds) external;
    @account(0)
    function currentId() external view returns (uint256);
}