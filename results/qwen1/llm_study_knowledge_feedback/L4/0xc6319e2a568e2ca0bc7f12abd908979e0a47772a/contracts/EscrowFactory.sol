import 'solana';

@program_id("EscrowFactory11111111111111111111111111111111")
contract EscrowFactory {
    uint64 constant STANDARD_DURATION = 8640000;

    uint64 public counter;
    mapping(address => uint64) public escrowCounters;
    address public lastEscrow;
    address public staking;
    uint64 public minimumStake;
    address public admin;
    address public kvstore;
    address public owner;

    event Launched(address token, address escrow);
    event LaunchedV2(address token, address escrow, string jobRequesterId);
    event SetStakingAddress(address stakingAddress);
    event SetMinumumStake(uint64 minimumStake);
    event SetKVStoreAddress(address kvStoreAddress);

    modifier onlyOwner() {
        require(tx.accounts.feePayer.key == owner, "Not owner");
        _;
    }

    @payer(feePayer)
    constructor() {}

    @mutableSigner(feePayer)
    function initialize(
        address _staking,
        uint64 _minimumStake,
        address _kvstore
    ) external virtual {
        require(_staking != address(0), "Zero Address");
        _setKVStoreAddress(_kvstore);
        _setStakingAddress(_staking);
        _setMinimumStake(_minimumStake);
        _setEscrowAdmin(tx.accounts.feePayer.key);
        owner = tx.accounts.feePayer.key;
    }

    @mutableSigner(feePayer)
    @account(stakingAccount)
    @mutableAccount(newEscrowDataAccount)
    @account(escrowProgram)
    function createEscrow(
        address _token,
        string calldata _jobRequesterId
    ) external returns (address) {
        require(admin != address(0), "Zero Address");

        counter++;
        lastEscrow = tx.accounts.newEscrowDataAccount.key;
        escrowCounters[lastEscrow] = counter;

        emit LaunchedV2(_token, lastEscrow, _jobRequesterId);
        return lastEscrow;
    }

    @mutableSigner(feePayer)
    @account(stakingAccount)
    @mutableAccount(newEscrowDataAccount)
    @account(tokenProgramAccount)
    @mutableAccount(fromTokenAccount)
    @mutableAccount(toTokenAccount)
    @account(escrowProgram)
    function createFundAndSetupEscrow(
        address _token,
        uint64 _amount,
        string calldata _jobRequesterId,
        address _reputationOracle,
        address _recordingOracle,
        address _exchangeOracle,
        string calldata _url,
        string calldata _hash
    ) external returns (address) {
        require(_amount > 0, "Amount is 0");
        require(admin != address(0), "Zero Address");

        counter++;
        lastEscrow = tx.accounts.newEscrowDataAccount.key;
        escrowCounters[lastEscrow] = counter;

        emit LaunchedV2(_token, lastEscrow, _jobRequesterId);

        return lastEscrow;
    }

    function hasEscrow(address _address) external view returns (bool) {
        return escrowCounters[_address] != 0;
    }

    @mutableSigner(feePayer)
    function setStakingAddress(address _stakingAddress) external onlyOwner {
        _setStakingAddress(_stakingAddress);
    }

    function _setStakingAddress(address _stakingAddress) private {
        require(_stakingAddress != address(0), "Zero Address");
        staking = _stakingAddress;
        emit SetStakingAddress(_stakingAddress);
    }

    @mutableSigner(feePayer)
    function setMinimumStake(uint64 _minimumStake) external onlyOwner {
        _setMinimumStake(_minimumStake);
    }

    function _setMinimumStake(uint64 _minimumStake) private {
        require(_minimumStake > 0, "Must be a positive number");
        minimumStake = _minimumStake;
        emit SetMinumumStake(minimumStake);
    }

    @mutableSigner(feePayer)
    function setAdmin(address _admin) external onlyOwner {
        _setEscrowAdmin(_admin);
    }

    function _setEscrowAdmin(address _admin) private {
        require(_admin != address(0), "Zero Address");
        admin = _admin;
    }

    @mutableSigner(feePayer)
    function setKVStoreAddress(address _kvstore) external onlyOwner {
        _setKVStoreAddress(_kvstore);
    }

    function _setKVStoreAddress(address _kvstore) private {
        require(_kvstore != address(0), "Zero Address");
        kvstore = _kvstore;
        emit SetKVStoreAddress(_kvstore);
    }
}