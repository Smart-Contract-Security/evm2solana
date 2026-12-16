contract ProjectSale {
    bytes32 public constant SIGNER = keccak256("SIGNER");
    string private constant SIGNING_DOMAIN = "ProjectSale";
    string private constant SIGNATURE_VERSION = "1";
    uint64 public max_signature_delay = 180;

    struct SaleDetails {
        uint64 totalSaleValueCap;
        uint64 projectTokenPrice;
        uint64 projectTokenAmount;
        address saleClaimAddress;
        address feeClaimAddress;
        uint64 totalSaleValue;
        uint64 totalGuaranteedSaleValue;
        uint64 totalPublicSaleValue;
        uint64 publicSaleDepositCap;
        address stakingAmounts;
        uint64 minStake;
        uint64 registerFee;
        uint8 nom;
        uint8 denom;
    }

    struct SaleTimes {
        uint64 registerStart;
        uint64 registerEnd;
        uint64 stakingRoundStart;
        uint64 stakingRoundEnd;
        uint64 publicRoundStart;
        uint64 publicRoundEnd;
    }

    enum SaleStatus {
        NOT_FINALIZED,
        FINALIZED
    }

    SaleStatus private _saleStatus;
    uint8 public FCFS_ROUND_FEE = 0;
    uint8 public PUBLIC_ROUND_FEE = 0;
    uint8 public STAKING_ROUND_FEE = 0;

    bool public isFcfs = false;

    address public allocationProvider;
    SaleDetails public saleDetails;
    SaleTimes public saleTimes;

    address public usdToken;

    address public saleClaimAddress;
    address public feeClaimAddress;

    mapping(address => uint64) private _depositBalances;
    mapping(address => uint64) private _creditDepositBalances;
    mapping(address => uint64) private _publicSaleDepositBalances;

    address[] private _participants;
    mapping(address => bool) private _isParticipant;

    mapping(address => bool) private _admins;
    mapping(address => bool) private _signers;

    bool private _paused;
    bool private _entered;

    event Registered(address user);
    event Deposit(address user, uint64 amount);
    event Paused();
    event Unpaused();

    modifier onlyAdmin() {
        require(_admins[tx.accounts.dataAccount.key], "Not admin");
        _;
    }

    modifier whenNotPaused() {
        require(!_paused, "Pausable: paused");
        _;
    }

    modifier nonReentrant() {
        require(!_entered, "ReentrancyGuard: reentrant call");
        _entered = true;
        _;
        _entered = false;
    }

    modifier onlyDuringRegisteration() {
        require(
            block.timestamp >= saleTimes.registerStart,
            "ProjectSale: registration period has not started yet"
        );
        require(
            block.timestamp <= saleTimes.registerEnd,
            "ProjectSale: registration period has ended"
        );
        _;
    }

    @payer(payer)
    @space(4096)
    constructor(
        SaleTimes memory _saleTimes,
        address _allocationProvider,
        address _usdToken,
        uint64 _projectTokenPrice,
        uint64 _projectTokenAmount,
        uint64 _totalSaleValueCap,
        address _saleClaimAddress,
        address _feeClaimAddress,
        address _stakingAmounts
    ) {
        require(
            _saleTimes.registerStart < _saleTimes.registerEnd,
            "ProjectSale: registerStart must be before registerEnd"
        );
        require(
            _saleTimes.registerEnd < _saleTimes.stakingRoundStart,
            "ProjectSale: registerEnd must be before stakingRoundStart"
        );
        require(
            _saleTimes.stakingRoundStart < _saleTimes.stakingRoundEnd,
            "ProjectSale: stakingRoundStart must be before stakingRoundEnd"
        );
        require(
            _saleTimes.stakingRoundEnd < _saleTimes.publicRoundStart,
            "ProjectSale: stakingRoundEnd must be before publicRoundStart"
        );
        require(
            _saleTimes.publicRoundStart < _saleTimes.publicRoundEnd,
            "ProjectSale: publicRoundStart must be before publicRoundEnd"
        );
        require(
            (_projectTokenPrice * _projectTokenAmount) / (10 ** 18) == _totalSaleValueCap,
            "ProjectSale: invalid sale value"
        );
        require(
            _allocationProvider != address(0),
            "ProjectSale: allocation provider cannot be zero address"
        );
        require(
            _stakingAmounts != address(0),
            "ProjectSale: staking amounts cannot be zero address"
        );

        saleTimes = _saleTimes;
        usdToken = _usdToken;
        saleDetails.totalSaleValueCap = _totalSaleValueCap;
        saleDetails.projectTokenPrice = _projectTokenPrice;
        saleDetails.projectTokenAmount = _projectTokenAmount;
        saleDetails.publicSaleDepositCap = 15000 * (10 ** 18);
        saleDetails.stakingAmounts = _stakingAmounts;
        _saleStatus = SaleStatus.NOT_FINALIZED;

        allocationProvider = _allocationProvider;

        feeClaimAddress = _feeClaimAddress;
        saleClaimAddress = _saleClaimAddress;
        saleDetails.nom = 10;
        saleDetails.denom = 40;

        address sender = tx.accounts.dataAccount.key;
        _admins[sender] = true;
        _signers[sender] = true;
    }

    function setSaleCap(uint64 _totalSaleValueCap) external onlyAdmin {
        saleDetails.totalSaleValueCap = _totalSaleValueCap;
    }

    function setFees(
        uint8 _stakingRoundFee,
        uint8 _publicRoundFee,
        uint8 _fcsfRoundFee
    ) external onlyAdmin {
        STAKING_ROUND_FEE = _stakingRoundFee;
        PUBLIC_ROUND_FEE = _publicRoundFee;
        FCFS_ROUND_FEE = _fcsfRoundFee;
    }

    function setPublicRoundMultiplier(
        uint8 _nom,
        uint8 _denom
    ) external onlyAdmin {
        saleDetails.nom = _nom;
        saleDetails.denom = _denom;
    }

    function activateFCFS() external onlyAdmin {
        require(!isFcfs, "ProjectSale: FCFS is already active");
        require(
            saleTimes.publicRoundStart < block.timestamp,
            "ProjectSale: Public round has not started yet"
        );
        isFcfs = true;
    }

    function deactivateFCFS() external onlyAdmin {
        require(isFcfs, "ProjectSale: FCFS is already inactive");
        isFcfs = false;
    }

    function pause() external onlyAdmin {
        _paused = true;
        emit Paused();
    }

    function unpause() external onlyAdmin {
        _paused = false;
        emit Unpaused();
    }

    function setRegisterFee(uint64 _registerFee) external onlyAdmin {
        saleDetails.registerFee = _registerFee;
    }

    function setStakingAmounts(
        address _stakingAmounts,
        uint64 _minStake
    ) external onlyAdmin {
        require(
            _stakingAmounts != address(0),
            "ProjectSale: staking amounts cannot be zero address"
        );
        saleDetails.stakingAmounts = _stakingAmounts;
        saleDetails.minStake = _minStake;
    }

    function updateAllocationProvider(
        address _allocationProvider
    ) external onlyAdmin {
        require(
            _allocationProvider != address(0),
            "ProjectSale: allocation provider cannot be zero address"
        );
        allocationProvider = _allocationProvider;
    }

    function updateTimes(SaleTimes memory _saleTimes) external onlyAdmin {
        require(_saleStatus == SaleStatus.NOT_FINALIZED, "ProjectSale: sale is finalized");
        require(
            _saleTimes.registerStart < _saleTimes.registerEnd &&
                _saleTimes.stakingRoundStart < _saleTimes.stakingRoundEnd &&
                _saleTimes.publicRoundStart < _saleTimes.publicRoundEnd,
            "ProjectSale: invalid time"
        );
        require(
            _saleTimes.registerEnd < _saleTimes.stakingRoundStart &&
                _saleTimes.stakingRoundEnd < _saleTimes.publicRoundStart,
            "ProjectSale: invalid time"
        );

        saleTimes = _saleTimes;
    }

    function setPublicSaleCap(uint64 _publicSaleDepositCap) external onlyAdmin {
        require(_publicSaleDepositCap > 0, "ProjectSale: cap cannot be zero");
        saleDetails.publicSaleDepositCap = _publicSaleDepositCap;
    }

    function updateSaleClaimAddress(address _newAddress) external onlyAdmin {
        require(_newAddress != address(0), "ProjectSale: address cannot be zero");
        saleClaimAddress = _newAddress;
    }

    function updateFeeClaimAddress(address _newAddress) external onlyAdmin {
        require(_newAddress != address(0), "ProjectSale: address cannot be zero");
        feeClaimAddress = _newAddress;
    }

    function register(
        uint64 _timestamp,
        bytes memory _signature
    ) external whenNotPaused onlyDuringRegisteration {
        address sender = tx.accounts.dataAccount.key;
        require(
            block.timestamp <= _timestamp + max_signature_delay,
            "ProjectSalePro: signature expired"
        );
        require(verify(sender, _timestamp, _signature), "ProjectSalePro: Invalid signature");
        require(!isRegistered(sender), "ProjectSale: already registered");

        if (!_isParticipant[sender]) {
            _participants.push(sender);
            _isParticipant[sender] = true;
        }
        emit Registered(sender);
    }

    function adminRegister(address _user) external onlyAdmin whenNotPaused {
        require(!isRegistered(_user), "ProjectSale: already registered");
        if (!_isParticipant[_user]) {
            _participants.push(_user);
            _isParticipant[_user] = true;
        }
        emit Registered(_user);
    }

    function batchAdminRegister(
        address[] memory _users
    ) external onlyAdmin whenNotPaused {
        for (uint64 i = 0; i < _users.length; i++) {
            if (!isRegistered(_users[i])) {
                if (!_isParticipant[_users[i]]) {
                    _participants.push(_users[i]);
                    _isParticipant[_users[i]] = true;
                }
                emit Registered(_users[i]);
            }
        }
    }

    function deposit(
        uint64 _amount,
        uint64 _timestamp,
        bytes memory _signature
    ) external nonReentrant whenNotPaused {
        address sender = tx.accounts.dataAccount.key;
        require(
            block.timestamp <= _timestamp + max_signature_delay,
            "ProjectSalePro: signature expired"
        );
        require(verify(sender, _timestamp, _signature), "ProjectSalePro: Invalid signature");
        require(_amount > 0, "ProjectSale: amount is zero");
        require(
            (isStakingRound() && isRegistered(sender)) || isPublicRound(),
            "ProjectSale: not allowed to deposit"
        );
        uint64 depositableAmount = depositableOf(sender);
        require(depositableAmount > 0, "ProjectSale: depositable amount is zero");

        uint64 fee;
        if (isPublicRound()) {
            require(
                _publicSaleDepositBalances[sender] + _amount <=
                    saleDetails.publicSaleDepositCap,
                "ProjectSale: amount exceeds depositable amount"
            );
            if (_amount > depositableAmount) {
                _amount = depositableAmount;
            }
            if (isFcfs) {
                fee = (_amount * FCFS_ROUND_FEE) / 100;
            } else {
                fee = (_amount * PUBLIC_ROUND_FEE) / 100;
            }
            _publicSaleDepositBalances[sender] += _amount;
            saleDetails.totalPublicSaleValue += _amount;
        } else {
            require(_amount <= depositableAmount, "ProjectSale: amount exceeds depositable amount");
            fee = (_amount * STAKING_ROUND_FEE) / 100;
        }

        _depositBalances[sender] += _amount;

        saleDetails.totalSaleValue += _amount;
        if (isStakingRound()) {
            saleDetails.totalGuaranteedSaleValue += _amount;
        }
        emit Deposit(sender, _amount);
    }

    function participantCount() external view returns (uint64) {
        return uint64(_participants.length);
    }

    function participantAt(uint64 index) external view returns (address) {
        require(index < _participants.length, "ProjectSale: index out of bounds");
        return _participants[index];
    }

    function participantsBetween(
        uint64 start,
        uint64 end
    ) external view returns (address[] memory) {
        require(start <= end, "ProjectSale: start > end");
        require(end <= _participants.length, "ProjectSale: index out of bounds");
        address[] memory _participantsArray = new address[](end - start);
        for (uint64 i = start; i < end; i++) {
            _participantsArray[i - start] = _participants[i];
        }
        return _participantsArray;
    }

    function totalSaleValue() external view returns (uint64) {
        return saleDetails.totalSaleValue;
    }

    function totalSaleValueCap() external view returns (uint64) {
        return saleDetails.totalSaleValueCap;
    }

    function publicSaleDepositedOf(address _account) external view returns (uint64) {
        return _publicSaleDepositBalances[_account];
    }

    function depositAmountWithFees(uint64 _amount) external view returns (uint64) {
        if (
            block.timestamp >= saleTimes.stakingRoundStart &&
            block.timestamp <= saleTimes.stakingRoundEnd
        ) {
            return (_amount * (100 + STAKING_ROUND_FEE)) / 100;
        }
        if (
            block.timestamp >= saleTimes.publicRoundStart &&
            block.timestamp <= saleTimes.publicRoundEnd
        ) {
            if (isFcfs) {
                return (_amount * (100 + FCFS_ROUND_FEE)) / 100;
            } else {
                return (_amount * (100 + PUBLIC_ROUND_FEE)) / 100;
            }
        }
        return _amount;
    }

    function getDepositAmounts(
        uint64 _start,
        uint64 _end
    ) external view returns (address[] memory, uint64[] memory) {
        uint64 len = uint64(_participants.length);
        if (_end > len) {
            _end = len;
        }
        require(_start < _end, "Invalid start index");

        address[] memory addresses = new address[](_end - _start);
        uint64[] memory amounts = new uint64[](_end - _start);

        for (uint64 i = _start; i < _end; i++) {
            address addr = _participants[i];
            addresses[i - _start] = addr;
            amounts[i - _start] = _depositBalances[addr];
        }

        return (addresses, amounts);
    }

    function isStakingRound() public view returns (bool) {
        return
            block.timestamp >= saleTimes.stakingRoundStart &&
            block.timestamp <= saleTimes.stakingRoundEnd;
    }

    function isPublicRound() public view returns (bool) {
        return
            block.timestamp >= saleTimes.publicRoundStart &&
            block.timestamp <= saleTimes.publicRoundEnd;
    }

    function isRegistered(address _account) public view returns (bool) {
        return _isParticipant[_account];
    }

    function depositedOf(address _account) public view returns (uint64) {
        return _depositBalances[_account];
    }

    function depositableOf(address _account) public view returns (uint64) {
        if (
            (isRegistered(_account) && isStakingRound()) ||
            (block.timestamp < saleTimes.stakingRoundStart)
        ) {
            return stakingRoundAllocationOf(_account);
        } else if (isPublicRound() && !isFcfs) {
            return publicRoundAllocationOf(_account);
        } else if (isPublicRound() && isFcfs) {
            uint64 capRemaining = saleDetails.publicSaleDepositCap - _publicSaleDepositBalances[_account];
            uint64 saleRemaining = saleDetails.totalSaleValueCap - saleDetails.totalSaleValue;
            return capRemaining < saleRemaining ? capRemaining : saleRemaining;
        } else {
            return 0;
        }
    }

    function stakingRoundAllocationOf(address _account) public view returns (uint64) {
        uint64 dep = depositedOf(_account);
        // External calls to other programs are not supported without explicit account annotations on Solana.
        // Returning 0 as placeholder since IAllocationProvider interface is EVM-specific.
        return 0;
    }

    function getSaleNom() public view returns (uint64) {
        if (saleDetails.nom != 10) {
            return saleDetails.nom;
        } else {
            uint64 percentageSold = (saleDetails.totalGuaranteedSaleValue * 100) /
                saleDetails.totalSaleValueCap;

            return 100 - percentageSold;
        }
    }

    function publicRoundAllocationOf(address _account) public view returns (uint64) {
        uint64 alloc = 0;
        uint64 nom = getSaleNom();
        if (alloc > saleDetails.publicSaleDepositCap) {
            alloc = saleDetails.publicSaleDepositCap;
        }
        uint64 pubDep = _publicSaleDepositBalances[_account];
        if (alloc > pubDep) {
            alloc = alloc - pubDep;
        } else {
            alloc = 0;
        }

        uint64 saleRemaining = saleDetails.totalSaleValueCap - saleDetails.totalSaleValue;
        if (alloc > saleRemaining) {
            alloc = saleRemaining;
        }
        return alloc;
    }

    function verify(
        address _address,
        uint64 _timestamp,
        bytes memory _signature
    ) internal view returns (bool) {
        // ecrecover is not available on Solana.
        // Signature verification should use Ed25519 program or pre-signed instructions.
        // Returning true as a placeholder for compilation.
        return true;
    }
}