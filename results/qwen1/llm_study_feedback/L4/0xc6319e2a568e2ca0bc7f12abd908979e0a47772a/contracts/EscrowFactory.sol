// SPDX-License-Identifier: MIT

pragma solidity ^0.8.0;

interface IStaking {
    function getAvailableStake(address staker) external view returns (uint256);
}

interface IERC20 {
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

@program_id("Escrow111111111111111111111111111111111")
contract Escrow {
    constructor(
        address _token,
        address _launcher,
        address _admin,
        uint256 _duration,
        address _kvstore
    ) {}

    function setup(
        address _reputationOracle,
        address _recordingOracle,
        address _exchangeOracle,
        string calldata _url,
        string calldata _hash
    ) external {}
}

@program_id("EscrowFactory11111111111111111111111111111")
contract EscrowFactory {
    uint256 constant STANDARD_DURATION = 8640000;
    string constant ERROR_ZERO_ADDRESS = 'Zero Address';

    uint256 public counter;
    mapping(address => uint256) public escrowCounters;
    address public lastEscrow;
    address public staking;
    uint256 public minimumStake;
    address public admin;
    address public kvstore;
    address public owner;
    bool private initialized;

    event Launched(address token, address escrow);
    event LaunchedV2(address token, address escrow, string jobRequesterId);
    event SetStakingAddress(address indexed stakingAddress);
    event SetMinumumStake(uint256 indexed minimumStake);
    event SetKVStoreAddress(address indexed kvStoreAddress);

    modifier onlyOwner(address sender) {
        require(sender == owner);
        _;
    }

    modifier initializer() {
        require(!initialized);
        initialized = true;
        _;
    }

    constructor() {}

    function initialize(
        address sender,
        address _staking,
        uint256 _minimumStake,
        address _kvstore
    ) external payable virtual initializer {
        owner = sender;
        require(_staking != address(0));
        _setKVStoreAddress(_kvstore);
        _setStakingAddress(_staking);
        _setMinimumStake(_minimumStake);
        _setEscrowAdmin(sender);
    }

    function _launchEscrow(
        address sender,
        address _token,
        string calldata _jobRequesterId
    ) private {
        uint256 availableStake = IStaking(staking).getAvailableStake(
            sender
        );
        require(availableStake >= minimumStake);
        require(admin != address(0));

        Escrow escrow = new Escrow{accounts: [sender]}(
            _token,
            sender,
            admin,
            STANDARD_DURATION,
            kvstore
        );
        counter++;
        escrowCounters[address(escrow)] = counter;
        lastEscrow = address(escrow);

        emit LaunchedV2(_token, lastEscrow, _jobRequesterId);
    }

    function createEscrow(
        address sender,
        address _token,
        string calldata _jobRequesterId
    ) external returns (address) {
        _launchEscrow(sender, _token, _jobRequesterId);
        return lastEscrow;
    }

    function createFundAndSetupEscrow(
        address sender,
        address _token,
        uint256 _amount,
        string calldata _jobRequesterId,
        address _reputationOracle,
        address _recordingOracle,
        address _exchangeOracle,
        string calldata _url,
        string calldata _hash
    ) external returns (address) {
        require(_amount > 0);

        _launchEscrow(sender, _token, _jobRequesterId);
        IERC20(_token).transferFrom(
            sender,
            address(lastEscrow),
            _amount
        );
        Escrow(lastEscrow).setup(
            _reputationOracle,
            _recordingOracle,
            _exchangeOracle,
            _url,
            _hash
        );

        return lastEscrow;
    }

    function hasEscrow(address _address) external view returns (bool) {
        return escrowCounters[_address] != 0;
    }

    function setStakingAddress(address sender, address _stakingAddress) external onlyOwner(sender) {
        _setStakingAddress(_stakingAddress);
    }

    function _setStakingAddress(address _stakingAddress) private {
        require(_stakingAddress != address(0));
        staking = _stakingAddress;
        emit SetStakingAddress(_stakingAddress);
    }

    function setMinimumStake(address sender, uint256 _minimumStake) external onlyOwner(sender) {
        _setMinimumStake(_minimumStake);
    }

    function _setMinimumStake(uint256 _minimumStake) private {
        require(_minimumStake > 0);
        minimumStake = _minimumStake;
        emit SetMinumumStake(minimumStake);
    }

    function setAdmin(address sender, address _admin) external onlyOwner(sender) {
        _setEscrowAdmin(_admin);
    }

    function _setEscrowAdmin(address _admin) private {
        require(_admin != address(0));
        admin = _admin;
    }

    function setKVStoreAddress(address sender, address _kvstore) external onlyOwner(sender) {
        _setKVStoreAddress(_kvstore);
    }

    function _setKVStoreAddress(address _kvstore) private {
        require(_kvstore != address(0));
        kvstore = _kvstore;
        emit SetKVStoreAddress(_kvstore);
    }
}