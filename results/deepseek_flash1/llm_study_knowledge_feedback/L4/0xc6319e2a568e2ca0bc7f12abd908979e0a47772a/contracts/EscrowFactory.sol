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
        require(tx.accounts.dataAccount.key == _owner, 'Not owner');
        _;
    }

    function initialize(
        address _staking,
        uint256 _minimumStake,
        address _kvstore
    ) external payable {
        require(_staking != address(0), ERROR_ZERO_ADDRESS);
        _setKVStoreAddress(_kvstore);
        _setStakingAddress(_staking);
        _setMinimumStake(_minimumStake);
        _setEscrowAdmin(tx.accounts.dataAccount.key);
        _owner = tx.accounts.dataAccount.key;
    }

    function _launchEscrow(
        address _token,
        string calldata _jobRequesterId,
        address _payer
    ) private {
        uint256 availableStake = IStaking(staking).getAvailableStake(
            _payer
        );
        require(availableStake >= minimumStake, 'Insufficient stake');
        require(admin != address(0), ERROR_ZERO_ADDRESS);

        address escrowAddress = address(new Escrow{
            @payer(_payer),
            @space(1024),
            @seed('escrow', _payer, counter)
        }(
            _token,
            _payer,
            admin,
            STANDARD_DURATION,
            kvstore
        ));
        counter++;
        escrowCounters[escrowAddress] = counter;
        lastEscrow = escrowAddress;

        emit LaunchedV2(_token, lastEscrow, _jobRequesterId);
    }

    function createEscrow(
        address _token,
        string calldata _jobRequesterId
    ) external returns (address) {
        _launchEscrow(_token, _jobRequesterId, tx.accounts.dataAccount.key);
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
        string calldata _hash
    ) external returns (address) {
        require(_amount > 0, 'Amount is 0');

        _launchEscrow(_token, _jobRequesterId, tx.accounts.dataAccount.key);
        IERC20(_token).safeTransferFrom(
            tx.accounts.dataAccount.key,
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