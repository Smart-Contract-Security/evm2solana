import 'solana';

@program_id("FCFAFaucetProgram11111111111111111111111111")
contract FCFAFaucet {
    address public owner;
    address public tokenInstance;

    uint64 public minClaim = 50000;
    uint64 public maxClaim = 100000;
    uint64 public cooldownPeriod = 86400;

    mapping(address => uint64) public lastClaimTimestamp;

    event ClaimsIssued(address payee, uint64 amount, uint64 timestamp);
    event LimitsUpdated(uint64 minClaimVal, uint64 maxClaimVal, uint64 cooldownPeriodVal);
    event OwnerWithdrawn(address ownerAddr, uint64 amount);

    @payer(payer)
    @space(256)
    constructor(address _tokenAddress) {
        owner = tx.accounts.payer.key;
        tokenInstance = _tokenAddress;
    }

    modifier onlyOwner() {
        require(tx.accounts.payer.key == owner);
        _;
    }

    @account({name: "payer", signer: true, writable: true})
    function claim(uint64 amount) external {
        require(amount >= minClaim && amount <= maxClaim);
        require(block.timestamp >= lastClaimTimestamp[tx.accounts.payer.key] + cooldownPeriod);

        lastClaimTimestamp[tx.accounts.payer.key] = block.timestamp;

        emit ClaimsIssued(tx.accounts.payer.key, amount, block.timestamp);
    }

    @account({name: "payer", signer: true, writable: true})
    function updateLimits(uint64 _minClaim, uint64 _maxClaim, uint64 _cooldown) external onlyOwner {
        require(_minClaim <= _maxClaim);
        minClaim = _minClaim;
        maxClaim = _maxClaim;
        cooldownPeriod = _cooldown;
        emit LimitsUpdated(_minClaim, _maxClaim, _cooldown);
    }

    @account({name: "payer", signer: true, writable: false})
    function setTokenAddress(address _newTokenAddress) external onlyOwner {
        require(_newTokenAddress != address(0));
        tokenInstance = _newTokenAddress;
    }

    @account({name: "payer", signer: true, writable: false})
    function reclaimFaucetFunds(uint64 amount) external onlyOwner {
        emit OwnerWithdrawn(owner, amount);
    }
}