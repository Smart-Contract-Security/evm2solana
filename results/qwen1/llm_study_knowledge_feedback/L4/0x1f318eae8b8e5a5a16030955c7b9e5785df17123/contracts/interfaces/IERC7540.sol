// SPDX-License-Identifier: MIT

interface IERC7540Operator {
    event OperatorSet(address controller, address operator, bool approved);

    function setOperator(address operator, bool approved) external returns (bool);

    function isOperator(address controller, address operator) external view returns (bool status);
}

interface IERC7540Deposit is IERC7540Operator {
    event DepositRequest(
        address controller, address owner, uint64 requestId, address sender, uint64 assets
    );

    function requestDeposit(uint64 assets, address controller, address owner) external returns (uint64 requestId);

    function pendingDepositRequest(uint64 requestId, address controller) external view returns (uint64 pendingAssets);

    function claimableDepositRequest(uint64 requestId, address controller)
        external
        view
        returns (uint64 claimableAssets);

    function deposit(uint64 assets, address receiver, address controller) external returns (uint64 shares);

    function mint(uint64 shares, address receiver, address controller) external returns (uint64 assets);
}

interface IERC7540Redeem is IERC7540Operator {
    event RedeemRequest(
        address controller, address owner, uint64 requestId, address sender, uint64 shares
    );

    function requestRedeem(uint64 shares, address controller, address owner) external returns (uint64 requestId);

    function pendingRedeemRequest(uint64 requestId, address controller) external view returns (uint64 pendingShares);

    function claimableRedeemRequest(uint64 requestId, address controller)
        external
        view
        returns (uint64 claimableShares);
}

interface IERC7540 is IERC7540Deposit, IERC7540Redeem {}