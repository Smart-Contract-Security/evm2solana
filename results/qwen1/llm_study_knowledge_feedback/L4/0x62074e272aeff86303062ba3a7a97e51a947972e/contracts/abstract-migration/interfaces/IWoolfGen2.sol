// SPDX-License-Identifier: NO LICENSE

interface IWoolfGen2 {
    @account(recipient)
    function mint(address recipient) external;
    @account(_recipient)
    function migrate(address[] calldata _recipient, uint64[] calldata _tokenIds) external;
    function currentId() external view returns (uint64);
}