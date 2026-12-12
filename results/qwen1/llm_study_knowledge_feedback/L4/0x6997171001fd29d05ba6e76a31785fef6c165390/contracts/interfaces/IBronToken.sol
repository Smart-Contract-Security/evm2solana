// SPDX-License-Identifier: MIT

interface IBronToken {

    @account(account, writable=false, signer=false)
    function loyaltyLock(address account, uint64 value) external;

    @account(account, writable=false, signer=false)
    function loyaltyUnlock(address account, uint64 value) external;

    @account(account, writable=false, signer=false)
    function availableBalanceOf(address account) external view returns (uint64);

    @account(account, writable=false, signer=false)
    function loyaltyLockedBalanceOf(address account) external view returns (uint64);

}