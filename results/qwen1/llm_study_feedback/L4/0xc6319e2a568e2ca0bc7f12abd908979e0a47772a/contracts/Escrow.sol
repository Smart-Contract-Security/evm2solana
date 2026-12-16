// SPDX-License-Identifier: MIT

pragma solidity ^0.8.0;

interface IERC20 {
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
}

library SafeERC20 {
    function safeTransfer(IERC20 token, address to, uint256 value) internal {
        require(token.transfer(to, value));
    }
}

contract ReentrancyGuard {
    bool private _entered;
    modifier nonReentrant() {
        require(!_entered);
        _entered = true;
        _;
        _entered = false;
    }
}

enum EscrowStatuses {
    Launched,
    Pending,
    Partial,
    Paid,
    Complete,
    Cancelled,
    ToCancel
}

interface IKVStore {
    function get(
        address _account,
        string memory _key
    ) external view returns (string memory);
}

@program_id("11111111111111111111111111111111")
contract Escrow is ReentrancyGuard {
    using SafeERC20 for IERC20;

    string private constant ERROR_ZERO_ADDRESS = 'Zero address';
    string private constant FEE_KEY = 'fee';
    uint8 private constant MAX_ORACLE_FEE = 25;
    uint32 private constant BULK_MAX_COUNT = 100;

    event IntermediateStorage(string url, string hash);
    event Pending(string manifest, string hash);
    event PendingV2(
        string manifest,
        string hash,
        address reputationOracle,
        address recordingOracle,
        address exchangeOracle
    );
    event PendingV3(
        string manifest,
        string hash,
        address reputationOracle,
        address recordingOracle,
        address exchangeOracle,
        uint8 reputationOracleFeePercentage,
        uint8 recordingOracleFeePercentage,
        uint8 exchangeOracleFeePercentage
    );
    event BulkTransfer(
        uint256 indexed txId,
        address[] recipients,
        uint256[] amounts,
        bool isPartial
    );
    event BulkTransferV2(
        uint256 indexed txId,
        address[] recipients,
        uint256[] amounts,
        bool isPartial,
        string finalResultsUrl
    );
    event BulkTransferV3(
        bytes32 indexed payoutId,
        address[] recipients,
        uint256[] amounts,
        bool isPartial,
        string finalResultsUrl,
        string finalResultsHash
    );
    event Cancelled();
    event Completed();
    event Fund(uint256 amount);
    event Withdraw(address token, uint256 amount);
    event CancellationRequested();
    event CancellationRefund(uint256 amount);
    event OracleFeeTransfer(address[] oracles, uint256[] amounts);

    EscrowStatuses public status;

    address public reputationOracle;
    address public recordingOracle;
    address public exchangeOracle;

    address public launcher;
    address public admin;
    address public escrowFactory;
    address public token;
    address public kvstore;

    uint8 public reputationOracleFeePercentage;
    uint8 public recordingOracleFeePercentage;
    uint8 public exchangeOracleFeePercentage;

    string public manifest;
    string public manifestHash;
    string public intermediateResultsUrl;
    string public intermediateResultsHash;
    string public finalResultsUrl;
    string public finalResultsHash;

    uint256 public duration;
    mapping(bytes32 => bool) private payouts;
    uint256 public fundAmount;
    uint256 public remainingFunds;
    uint256 public reservedFunds;

    @payer(payer)
    constructor(
        address _token,
        address _launcher,
        address _admin,
        uint256 _duration,
        address _kvstore,
        address payer
    ) {
        require(_launcher != address(0));
        require(_admin != address(0));
        require(_token != address(0));
        require(_kvstore != address(0));
        require(_duration > 0);

        token = _token;
        launcher = _launcher;
        admin = _admin;
        kvstore = _kvstore;
        escrowFactory = msg.sender;

        status = EscrowStatuses.Launched;
        duration = _duration + block.timestamp;
    }

    function getBalance() public view returns (uint256) {
        return getTokenBalance(token);
    }

    function getTokenBalance(address _token) public view returns (uint256) {
        return IERC20(_token).balanceOf(address(this));
    }

    function setup(
        address _reputationOracle,
        address _recordingOracle,
        address _exchangeOracle,
        string calldata _manifest,
        string calldata _manifestHash,
        address caller
    ) external adminLauncherOrFactory(caller) notExpired {
        require(_reputationOracle != address(0));
        require(_recordingOracle != address(0));
        require(_exchangeOracle != address(0));

        uint8 _reputationOracleFeePercentage = _getOracleFee(_reputationOracle);
        uint8 _recordingOracleFeePercentage = _getOracleFee(_recordingOracle);
        uint8 _exchangeOracleFeePercentage = _getOracleFee(_exchangeOracle);

        require(status == EscrowStatuses.Launched);

        reputationOracle = _reputationOracle;
        recordingOracle = _recordingOracle;
        exchangeOracle = _exchangeOracle;

        reputationOracleFeePercentage = _reputationOracleFeePercentage;
        recordingOracleFeePercentage = _recordingOracleFeePercentage;
        exchangeOracleFeePercentage = _exchangeOracleFeePercentage;

        manifest = _manifest;
        manifestHash = _manifestHash;
        status = EscrowStatuses.Pending;

        uint256 balance = getBalance();
        require(balance > 0);

        fundAmount = balance;
        uint256 reputationOracleFee = (balance *
            _reputationOracleFeePercentage) / 100;
        uint256 recordingOracleFee = (balance * _recordingOracleFeePercentage) /
            100;
        uint256 exchangeOracleFee = (balance * _exchangeOracleFeePercentage) /
            100;
        remainingFunds =
            balance -
            reputationOracleFee -
            recordingOracleFee -
            exchangeOracleFee;

        emit PendingV3(
            _manifest,
            _manifestHash,
            _reputationOracle,
            _recordingOracle,
            _exchangeOracle,
            _reputationOracleFeePercentage,
            _recordingOracleFeePercentage,
            _exchangeOracleFeePercentage
        );
        emit Fund(balance);
    }

    function _getOracleFee(address _oracle) private view returns (uint8) {
        return _parseUint8(IKVStore(kvstore).get(_oracle, FEE_KEY));
    }

    function _parseUint8(string memory _value) private pure returns (uint8) {
        bytes memory valueBytes = bytes(_value);
        require(valueBytes.length > 0);

        uint256 parsedValue = 0;
        for (uint256 i = 0; i < valueBytes.length; i++) {
            uint8 c = uint8(valueBytes[i]);
            require(c >= 48 && c <= 57);
            parsedValue = parsedValue * 10 + (c - 48);
            require(parsedValue <= MAX_ORACLE_FEE);
        }

        return uint8(parsedValue);
    }

    function requestCancellation(
        address caller
    )
        external
        adminOrLauncher(caller)
        nonReentrant
    {
        require(
            status != EscrowStatuses.ToCancel &&
                (remainingFunds != 0 || status == EscrowStatuses.Launched)
        );

        EscrowStatuses previousStatus = status;
        status = EscrowStatuses.ToCancel;
        emit CancellationRequested();

        if (duration <= block.timestamp) {
            _finalize();
            return;
        }

        if (previousStatus == EscrowStatuses.Launched) {
            uint256 balance = getBalance();
            if (balance > 0) {
                IERC20(token).safeTransfer(launcher, balance);
            }
            status = EscrowStatuses.Cancelled;
            emit Cancelled();
        }
    }

    function withdraw(
        address _token,
        address caller
    ) external adminOrLauncher(caller) nonReentrant {
        uint256 amount;
        if (_token == token) {
            uint256 balance = getBalance();
            uint256 lockedFunds = remainingFunds +
                ((fundAmount * reputationOracleFeePercentage) / 100) +
                ((fundAmount * recordingOracleFeePercentage) / 100) +
                ((fundAmount * exchangeOracleFeePercentage) / 100);
            require(balance > lockedFunds);
            amount = balance - lockedFunds;
        } else {
            amount = getTokenBalance(_token);
        }

        require(amount > 0);
        IERC20(_token).safeTransfer(caller, amount);

        emit Withdraw(_token, amount);
    }

    function cancel(address caller) external notExpired adminOrReputationOracle(caller) {
        require(status == EscrowStatuses.ToCancel);
        require(reservedFunds == 0);
        _finalize();
    }

    function complete(address caller) external notExpired adminOrReputationOracle(caller) {
        require(
            status == EscrowStatuses.Paid ||
                status == EscrowStatuses.Partial ||
                (status == EscrowStatuses.Pending &&
                    bytes(intermediateResultsUrl).length > 0 &&
                    reservedFunds == 0)
        );
        _finalize();
    }

    function _finalize() private {
        bool isCancellation = status == EscrowStatuses.ToCancel;
        uint256 _remainingFunds = remainingFunds;

        uint256 _reputationOracleFee = (fundAmount *
            reputationOracleFeePercentage) / 100;
        uint256 _recordingOracleFee = (fundAmount *
            recordingOracleFeePercentage) / 100;
        uint256 _exchangeOracleFee = (fundAmount *
            exchangeOracleFeePercentage) / 100;
        uint256 _totalOracleFee = _reputationOracleFee +
            _recordingOracleFee +
            _exchangeOracleFee;

        IERC20 tokenContract = IERC20(token);

        fundAmount = 0;
        remainingFunds = 0;
        reservedFunds = 0;

        if (bytes(intermediateResultsUrl).length != 0) {
            address[] memory oracles = new address[](3);
            uint256[] memory amounts = new uint256[](3);

            oracles[0] = reputationOracle;
            oracles[1] = recordingOracle;
            oracles[2] = exchangeOracle;
            amounts[0] = _reputationOracleFee;
            amounts[1] = _recordingOracleFee;
            amounts[2] = _exchangeOracleFee;

            if (_reputationOracleFee > 0) {
                tokenContract.safeTransfer(
                    reputationOracle,
                    _reputationOracleFee
                );
            }
            if (_recordingOracleFee > 0) {
                tokenContract.safeTransfer(
                    recordingOracle,
                    _recordingOracleFee
                );
            }
            if (_exchangeOracleFee > 0) {
                tokenContract.safeTransfer(exchangeOracle, _exchangeOracleFee);
            }

            emit OracleFeeTransfer(oracles, amounts);
        } else {
            _remainingFunds += _totalOracleFee;
        }

        if (_remainingFunds > 0) {
            tokenContract.safeTransfer(launcher, _remainingFunds);
            if (isCancellation) {
                emit CancellationRefund(_remainingFunds);
            }
        }

        if (isCancellation) {
            status = EscrowStatuses.Cancelled;
            emit Cancelled();
        } else {
            status = EscrowStatuses.Complete;
            emit Completed();
        }
    }

    function storeResults(
        string calldata _url,
        string calldata _hash,
        uint256 _fundsToReserve,
        address caller
    ) external adminOrRecordingOracle(caller) notExpired {
        require(
            status == EscrowStatuses.Pending ||
                status == EscrowStatuses.Partial ||
                status == EscrowStatuses.ToCancel
        );
        if (_fundsToReserve > 0) {
            require(bytes(_url).length != 0);
            require(bytes(_hash).length != 0);
        }
        require(
            _fundsToReserve <= remainingFunds - reservedFunds
        );

        intermediateResultsUrl = _url;
        intermediateResultsHash = _hash;
        reservedFunds += _fundsToReserve;

        emit IntermediateStorage(_url, _hash);

        if (status == EscrowStatuses.ToCancel) {
            if (_fundsToReserve == 0) {
                _finalize();
                return;
            }

            uint256 unreservedFunds = remainingFunds - reservedFunds;
            if (unreservedFunds > 0) {
                IERC20(token).safeTransfer(launcher, unreservedFunds);
                emit CancellationRefund(unreservedFunds);
                remainingFunds = reservedFunds;
            }
        }
    }

    function bulkPayOut(
        address[] calldata _recipients,
        uint256[] calldata _amounts,
        string calldata _url,
        string calldata _hash,
        string calldata _payoutId,
        bool forceComplete,
        address caller
    ) external adminOrReputationOracle(caller) notExpired nonReentrant {
        bytes32 payoutId = keccak256(bytes(_payoutId));
        require(remainingFunds != 0);
        require(!payouts[payoutId]);
        uint256 length = _amounts.length;
        require(_recipients.length == length);
        require(length > 0);
        require(length <= BULK_MAX_COUNT);
        require(
            bytes(_url).length != 0 && bytes(_hash).length != 0
        );

        IERC20 erc20 = IERC20(token);
        uint256 totalBulkAmount;

        for (uint256 i; i < length; ) {
            uint256 amount = _amounts[i];
            require(amount > 0);
            totalBulkAmount += amount;
            unchecked {
                ++i;
            }
        }

        require(totalBulkAmount <= reservedFunds);

        unchecked {
            remainingFunds -= totalBulkAmount;
            reservedFunds -= totalBulkAmount;
        }

        for (uint256 i; i < length; ) {
            erc20.safeTransfer(_recipients[i], _amounts[i]);
            unchecked {
                ++i;
            }
        }

        finalResultsUrl = _url;
        finalResultsHash = _hash;
        payouts[payoutId] = true;

        bool isPartial = remainingFunds != 0 && !forceComplete;

        emit BulkTransferV3(
            payoutId,
            _recipients,
            _amounts,
            isPartial,
            _url,
            _hash
        );

        if (!isPartial) {
            _finalize();
        } else if (status != EscrowStatuses.ToCancel) {
            status = EscrowStatuses.Partial;
        }
    }

    modifier adminOrLauncher(address caller) {
        require(caller == admin || caller == launcher);
        _;
    }

    modifier adminLauncherOrFactory(address caller) {
        require(
            caller == admin ||
                caller == launcher ||
                caller == escrowFactory
        );
        _;
    }

    modifier adminOrReputationOracle(address caller) {
        require(
            caller == admin || caller == reputationOracle
        );
        _;
    }

    modifier adminOrRecordingOracle(address caller) {
        require(
            caller == admin || caller == recordingOracle
        );
        _;
    }

    modifier notExpired() {
        require(duration > block.timestamp);
        _;
    }
}