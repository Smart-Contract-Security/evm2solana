import 'solana';

@program_id("MerchantRegistry111111111111111111111111111111111")
contract MerchantRegistry {
    struct Merchant {
        address settlementWallet;
        bool active;
        uint64 registeredAt;
    }

    address private _owner;
    mapping(bytes32 => Merchant) private _merchants;

    event MerchantRegistered(bytes32 merchantId, address settlementWallet);
    event MerchantWalletUpdated(bytes32 merchantId, address oldWallet, address newWallet);
    event MerchantSuspended(bytes32 merchantId);
    event MerchantReactivated(bytes32 merchantId);

    @payer(payer)
    constructor() {
        _owner = tx.accounts.payer.key;
    }

    modifier onlyOwner() {
        require(tx.accounts.payer.key == _owner);
        _;
    }

    function registerMerchant(bytes32 merchantId, address settlementWallet) external onlyOwner {
        require(settlementWallet != address(0));
        require(_merchants[merchantId].registeredAt == 0);
        _merchants[merchantId] = Merchant({
            settlementWallet: settlementWallet,
            active: true,
            registeredAt: block.timestamp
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