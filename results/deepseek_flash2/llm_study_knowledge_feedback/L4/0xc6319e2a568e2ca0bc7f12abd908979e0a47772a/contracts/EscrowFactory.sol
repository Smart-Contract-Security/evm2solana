// SPDX-License-Identifier: MIT

import 'solana';

contract EscrowFactory {
    // all Escrows will have this duration.
    uint256 constant STANDARD_DURATION = 8640000;
    string constant ERROR_ZERO_ADDRESS = 'Zero Address';

    uint256 public counter;
    mapping(address => uint256) public escrowCounters;
    address public lastEscrow;
    address public staking;
    uint256 public minimumStake;
    address public admin;
    address public kvstore;

    event Launched(address token, address escrow);
    event LaunchedV2(address token, address escrow, string jobRequesterId);
    event SetStakingAddress(address indexed stakingAddress);
    event SetMinumumStake(uint256 indexed minimumStake);
    event SetKVStoreAddress(address indexed kvStoreAddress);

    address private _owner;

    modifier onlyOwner() {
        require(tx.accounts.signer.key == _owner, 'Not owner');
        _;
    }

    function initialize(
        address _staking,
        uint256 _minimumStake,
        address _kvstore
    ) external {
        require(_owner == address(0), 'Already initialized');
        _owner = tx.accounts.signer.key;
        require(_staking != address(0), ERROR_ZERO_ADDRESS);
        _setKVStoreAddress(_kvstore);
        _setStakingAddress(_staking);
        _setMinimumStake(_minimumStake);
        _setEscrowAdmin(tx.accounts.signer.key);
    }

    function _launchEscrow(
        address _token,
        string calldata _jobRequesterId,
        address _escrowAccount,
        address _escrowProgram
    ) private {
        uint256 availableStake = IStaking(staking).getAvailableStake(
            tx.accounts.signer.key
        );
        require(availableStake >= minimumStake, 'Insufficient stake');
        require(admin != address(0), ERROR_ZERO_ADDRESS);

        // Create new Escrow contract
        address escrow = address(new Escrow{
            @payer(tx.accounts.payer),
            @space(1024),
            @seed('escrow', tx.accounts.signer.key, counter)
        }(_token, tx.accounts.signer.key, admin, STANDARD_DURATION, kvstore));
        
        counter++;
        escrowCounters[escrow] = counter;
        lastEscrow = escrow;

        emit LaunchedV2(_token, lastEscrow, _jobRequesterId);
    }

    function createEscrow(
        address _token,
        string calldata _jobRequesterId,
        address _escrowAccount,
        address _escrowProgram
    ) external returns (address) {
        _launchEscrow(_token, _jobRequesterId, _escrowAccount, _escrowProgram);
        return lastEscrow;
    }

    function createFundAndSetupEscrow(
        address _token,
        uint256 _amount,
        string calldata _jobRequesterId,
        address _reputationOracle,
        address _recordingOracle,
        address _exchangeOracle,
        string calldata _url,
        string calldata _hash,
        address _escrowAccount,
        address _escrowProgram
    ) external returns (address) {
        require(_amount > 0, 'Amount is 0');

        _launchEscrow(_token, _jobRequesterId, _escrowAccount, _escrowProgram);
        
        // Transfer tokens to escrow
        IERC20(_token).transferFrom(
            tx.accounts.signer.key,
            lastEscrow,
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

    function setStakingAddress(address _stakingAddress) external onlyOwner {
        _setStakingAddress(_stakingAddress);
    }

    function _setStakingAddress(address _stakingAddress) private {
        require(_stakingAddress != address(0), ERROR_ZERO_ADDRESS);
        staking = _stakingAddress;
        emit SetStakingAddress(_stakingAddress);
    }

    function setMinimumStake(uint256 _minimumStake) external onlyOwner {
        _setMinimumStake(_minimumStake);
    }

    function _setMinimumStake(uint256 _minimumStake) private {
        require(_minimumStake > 0, 'Must be a positive number');
        minimumStake = _minimumStake;
        emit SetMinumumStake(minimumStake);
    }

    function setAdmin(address _admin) external onlyOwner {
        _setEscrowAdmin(_admin);
    }

    function _setEscrowAdmin(address _admin) private {
        require(_admin != address(0), ERROR_ZERO_ADDRESS);
        admin = _admin;
    }

    function setKVStoreAddress(address _kvstore) external onlyOwner {
        _setKVStoreAddress(_kvstore);
    }

    function _setKVStoreAddress(address _kvstore) private {
        require(_kvstore != address(0), ERROR_ZERO_ADDRESS);
        kvstore = _kvstore;
        emit SetKVStoreAddress(_kvstore);
    }
}

// Interface for IStaking
interface IStaking {
    function getAvailableStake(address staker) external view returns (uint256);
}

// Interface for IERC20 (simplified)
interface IERC20 {
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

// Escrow contract (simplified for compilation)
contract Escrow {
    address public token;
    address public launcher;
    address public admin;
    uint256 public duration;
    address public kvstore;

    constructor(
        address _token,
        address _launcher,
        address _admin,
        uint256 _duration,
        address _kvstore
    ) {
        token = _token;
        launcher = _launcher;
        admin = _admin;
        duration = _duration;
        kvstore = _kvstore;
    }

    function setup(
        address _reputationOracle,
        address _recordingOracle,
        address _exchangeOracle,
        string calldata _url,
        string calldata _hash
    ) external {
        // Setup logic would go here
    }
}