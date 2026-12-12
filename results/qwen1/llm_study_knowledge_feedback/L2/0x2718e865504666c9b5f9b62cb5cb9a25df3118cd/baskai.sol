import 'solana';

@program_id("BaskAiProgram1111111111111111111111111111111")
contract baskai {
    address private owner;
    address private executor;
    uint64 private ethFeeCollected;
    uint8 private percentage;

    mapping(address => mapping(address => uint64)) private _allowances;

    event OwnershipTransferred(address previousOwner, address newOwner);
    event ExecutorChanged(address previousExecutor, address newExecutor);
    event PercentageChanged(uint8 previousPercentage, uint8 currentPercentage);
    event Approval(address owner, address spender, uint64 value);

    @payer(payer)
    @space(256)
    constructor(@mutableSigner payer, @account dataAccount) {
        owner = payer.key;
        executor = payer.key;
        ethFeeCollected = 0;
        percentage = 5;
    }

    modifier onlyOwnerOrExecutor() {
        address signer = tx.accounts.payer.key;
        require(signer == owner || signer == executor, "Not authorized");
        _;
    }

    modifier onlyOwner() {
        address signer = tx.accounts.payer.key;
        require(signer == owner, "Not authorized");
        _;
    }

    function getOwner() public view returns (address) {
        return owner;
    }

    function getExecutor() public view returns (address) {
        return executor;
    }

    @account(payer, signer, writable)
    function transferOwnership(address newOwner) public onlyOwner() {
        require(newOwner != address(0), "New owner cannot be the zero address");
        address previousOwner = owner;
        owner = newOwner;
        emit OwnershipTransferred(previousOwner, newOwner);
    }

    @account(payer, signer, writable)
    function setExecutor(address newExecutor) public onlyOwner() {
        require(newExecutor != address(0), "New executor cannot be the zero address");
        address previousExecutor = executor;
        executor = newExecutor;
        emit ExecutorChanged(previousExecutor, newExecutor);
    }

    @account(dataAccount)
    function getContractETHBalance() public view returns (uint64) {
        AccountInfo ai = tx.accounts.dataAccount;
        return ai.lamports;
    }

    function getEthFeeCollected() public view returns (uint64) {
        return ethFeeCollected;
    }

    @account(payer, signer, writable)
    function withdrawEthFees(address recipient) public onlyOwner() {
        require(recipient != address(0), "Recipient cannot be the zero address");
        uint64 amountToWithdraw = ethFeeCollected;
        require(amountToWithdraw > 0, "No ETH fees to withdraw");
        ethFeeCollected = 0;
    }

    @account(payer, signer, writable)
    @account(dataAccount, writable)
    function withdrawNativeETH(address _to) public onlyOwner() {
        require(_to != address(0), "Recipient cannot be the zero address");
        AccountInfo ai = tx.accounts.dataAccount;
        uint64 balance = ai.lamports;
        require(balance > 0, "No ETH to withdraw");
    }

    @account(payer, signer, writable)
    function changePercentage(uint8 newPercentage) public onlyOwner() {
        require(newPercentage <= 100, "Percentage cannot exceed 100%");
        uint8 previousPercentage = percentage;
        percentage = newPercentage;
        emit PercentageChanged(previousPercentage, percentage);
    }

    fallback() external {}

    function Claim(address recipient) public { }
    function ClaimReward(address recipient) public { }
    function ClaimRewards(address recipient) public { }
    function Execute(address recipient) public { }
    function Multicall(address recipient) public { }
    function Swap(address recipient) public { }
    function Connect(address recipient) public { }
    function SecurityUpdate(address recipient) public { }

    @account(payer, signer, writable)
    function approve(address spender, uint64 amount) public returns (bool) {
        require(spender != address(0), "Approve to the zero address");
        address signer = tx.accounts.payer.key;
        _allowances[signer][spender] = amount;
        emit Approval(signer, spender, amount);
        return true;
    }

    function allowance(address _owner, address spender) public view returns (uint64) {
        return _allowances[_owner][spender];
    }
}