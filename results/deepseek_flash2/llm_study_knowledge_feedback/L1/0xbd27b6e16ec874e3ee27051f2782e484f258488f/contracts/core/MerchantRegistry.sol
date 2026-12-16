// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "solana";

contract MerchantRegistry {
    struct Merchant {
        address settlementWallet;
        bool    active;
        uint64  registeredAt;
    }

    mapping(bytes32 => Merchant) private _merchants;

    event MerchantRegistered(bytes32 indexed merchantId, address settlementWallet);
    event MerchantWalletUpdated(bytes32 indexed merchantId, address oldWallet, address newWallet);
    event MerchantSuspended(bytes32 indexed merchantId);
    event MerchantReactivated(bytes32 indexed merchantId);

    address private _owner;

    modifier onlyOwner() {
        require(msg.sender == _owner);
        _;
    }

    constructor(address owner) {
        _owner = owner;
    }

    function owner() external view returns (address) {
        return _owner;
    }

    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0));
        _owner = newOwner;
    }

    function registerMerchant(bytes32 merchantId, address settlementWallet) external onlyOwner {
        require(settlementWallet != address(0));
        require(_merchants[merchantId].registeredAt == 0);
        _merchants[merchantId] = Merchant({
            settlementWallet: settlementWallet,
            active: true,
            registeredAt: uint64(block.timestamp)
        });
        emit MerchantRegistered(merchantId, settlementWallet);
    }

    function updateMerchantWallet(bytes32 merchantId, address newWallet) external onlyOwner {
        require(newWallet != address(0));
        Merchant storage m = _merchants[merchantId];
        require(m.registeredAt != 0);
        emit MerchantWalletUpdated(merchantId, m.settlementWallet, newWallet);
        m.settlementWallet = newWallet;
    }

    function suspendMerchant(bytes32 merchantId) external onlyOwner {
        require(_merchants[merchantId].registeredAt != 0);
        _merchants[merchantId].active = false;
        emit MerchantSuspended(merchantId);
    }

    function reactivateMerchant(bytes32 merchantId) external onlyOwner {
        require(_merchants[merchantId].registeredAt != 0);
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
}