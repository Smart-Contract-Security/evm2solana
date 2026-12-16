// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

@program_id("MerchReg111111111111111111111111111111111")
contract MerchantRegistry {
    struct Merchant {
        address settlementWallet;
        bool    active;
        uint256 registeredAt;
    }

    mapping(bytes32 => Merchant) private _merchants;
    address private _owner;

    event MerchantRegistered(bytes32 indexed merchantId, address settlementWallet);
    event MerchantWalletUpdated(bytes32 indexed merchantId, address oldWallet, address newWallet);
    event MerchantSuspended(bytes32 indexed merchantId);
    event MerchantReactivated(bytes32 indexed merchantId);

    modifier onlyOwner() {
        require(tx.accounts[0].key == _owner, "NotOwner");
        _;
    }

    @payer(payer)
    constructor(address payer) {
        _owner = tx.accounts[0].key;
    }

    function registerMerchant(bytes32 merchantId, address settlementWallet) external onlyOwner {
        require(settlementWallet != address(0), "ZeroAddress");
        require(_merchants[merchantId].registeredAt == 0, "MerchantAlreadyRegistered");
        _merchants[merchantId] = Merchant({
            settlementWallet: settlementWallet,
            active: true,
            registeredAt: block.timestamp
        });
        emit MerchantRegistered(merchantId, settlementWallet);
    }

    function updateMerchantWallet(bytes32 merchantId, address newWallet) external onlyOwner {
        require(newWallet != address(0), "ZeroAddress");
        Merchant storage m = _merchants[merchantId];
        require(m.registeredAt != 0, "MerchantNotFound");
        emit MerchantWalletUpdated(merchantId, m.settlementWallet, newWallet);
        m.settlementWallet = newWallet;
    }

    function suspendMerchant(bytes32 merchantId) external onlyOwner {
        require(_merchants[merchantId].registeredAt != 0, "MerchantNotFound");
        _merchants[merchantId].active = false;
        emit MerchantSuspended(merchantId);
    }

    function reactivateMerchant(bytes32 merchantId) external onlyOwner {
        require(_merchants[merchantId].registeredAt != 0, "MerchantNotFound");
        _merchants[merchantId].active = true;
        emit MerchantReactivated(merchantId);
    }

    function getMerchant(bytes32 merchantId) external view returns (Merchant memory) {
        return _merchants[merchantId];
    }

    function getMerchantWallet(bytes32 merchantId) external view returns (address) {
        return _merchants[merchantId].settlementWallet;
    }

    function isMerchantActive(bytes32 merchantId) external view returns (bool) {
        return _merchants[merchantId].active;
    }

    function owner() external view returns (address) {
        return _owner;
    }
}