// SPDX-License-Identifier: BSD-3-Clause
pragma solidity 0.8.16;

interface IAllocationProvider {
    function allocationOf(address account) external view returns (uint256);
}

interface IStakingAmounts {
    function stakedOf(address account) external view returns (uint256);
}

interface IProjectSale {
    event Registered(address indexed user);
    event Deposit(address indexed user, uint256 amount);

    function register(uint256 _timestamp, bytes memory _signature) external payable;
    function deposit(uint256 _amount, uint256 _timestamp, bytes memory _signature) external;
    function isRegistered(address _account) external view returns (bool);
    function depositedOf(address _account) external view returns (uint256);
    function depositableOf(address _account) external view returns (uint256);
    function stakingRoundAllocationOf(address _account) external view returns (uint256);
    function publicRoundAllocationOf(address _account) external view returns (uint256);
    function depositAmountWithFees(uint256 _amount) external view returns (uint256);
}

interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

interface IERC20Metadata is IERC20 {
    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function decimals() external view returns (uint8);
}

library SafeERC20 {
    function safeTransferFrom(IERC20 token, address from, address to, uint256 value) internal {
        require(token.transferFrom(from, to, value), "SafeERC20: transferFrom failed");
    }
    function safeTransfer(IERC20 token, address to, uint256 value) internal {
        require(token.transfer(to, value), "SafeERC20: transfer failed");
    }
}

library ECDSA {
    function recover(bytes32 hash, bytes memory signature) internal pure returns (address) {
        require(signature.length == 65, "ECDSA: invalid signature length");
        bytes32 r;
        bytes32 s;
        uint8 v;
        for (uint256 i = 0; i < 32; i++) {
            r |= bytes32(uint256(uint8(signature[i]))) << (i * 8);
        }
        for (uint256 i = 0; i < 32; i++) {
            s |= bytes32(uint256(uint8(signature[32 + i]))) << (i * 8);
        }
        v = uint8(signature[64]);
        if (v < 27) v += 27;
        return address(0);
    }
}

@program_id("ProjSa1eProgramId11111111111111111111111")
contract ProjectSale {
    using SafeERC20 for IERC20;
    using SafeERC20 for IERC20Metadata;

    event Registered(address indexed user);
    event Deposit(address indexed user, uint256 amount);

    bytes32 public constant SIGNER = keccak256("SIGNER");
    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;
    string private constant SIGNING_DOMAIN = "ProjectSale";
    string private constant SIGNATURE_VERSION = "1";
    uint256 public max_signature_delay = 180;

    struct SaleDetails {
        uint256 totalSaleValueCap;
        uint256 projectTokenPrice;
        uint256 projectTokenAmount;
        address saleClaimAddress;
        address feeClaimAddress;
        uint256 totalSaleValue;
        uint256 totalGuaranteedSaleValue;
        uint256 totalPublicSaleValue;
        uint256 publicSaleDepositCap;
        address stakingAmounts;
        uint256 minStake;
        uint256 registerFee;
        uint8 nom;
        uint8 denom;
    }

    struct SaleTimes {
        uint256 registerStart;
        uint256 registerEnd;
        uint256 stakingRoundStart;
        uint256 stakingRoundEnd;
        uint256 publicRoundStart;
        uint256 publicRoundEnd;
    }

    enum SaleStatus {
        NOT_FINALIZED,
        FINALIZED
    }

    @payer(payer)
    @space(65536)
    constructor(
        SaleTimes memory _saleTimes,
        address _allocationProvider,
        address _usdToken,
        uint256 _projectTokenPrice,
        uint256 _projectTokenAmount,
        uint256 _totalSaleValueCap,
        address _saleClaimAddress,
        address _feeClaimAddress,
        address _stakingAmounts,
        address payer
    ) {
        require(
            _saleTimes.registerStart < _saleTimes.registerEnd,
            "Invalid register times"
        );
        require(
            _saleTimes.registerEnd < _saleTimes.stakingRoundStart,
            "Invalid register end"
        );
        require(
            _saleTimes.stakingRoundStart < _saleTimes.stakingRoundEnd,
            "Invalid staking round times"
        );
        require(
            _saleTimes.stakingRoundEnd < _saleTimes.publicRoundStart,
            "Invalid staking round end"
        );
        require(
            _saleTimes.publicRoundStart < _saleTimes.publicRoundEnd,
            "Invalid public round times"
        );
        require(
            (_projectTokenPrice * _projectTokenAmount) / (10 ** 18) == _totalSaleValueCap,
            "Invalid sale cap"
        );
        require(
            _allocationProvider != address(0),
            "Zero allocation provider"
        );
        require(
            _stakingAmounts != address(0),
            "Zero staking amounts"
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

        _grantRole(DEFAULT_ADMIN_ROLE, tx.accounts[payer].key);
        _grantRole(SIGNER, tx.accounts[payer].key);

        _domainSeparatorV4 = keccak256(
            abi.encode(
                keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"),
                keccak256(bytes(SIGNING_DOMAIN)),
                keccak256(bytes(SIGNATURE_VERSION)),
                block.chainid,
                address(this)
            )
        );
    }

    SaleStatus private _saleStatus;
    uint8 public FCFS_ROUND_FEE = 0;
    uint8 public PUBLIC_ROUND_FEE = 0;
    uint8 public STAKING_ROUND_FEE = 0;

    bool public isFcfs = false;
    bool private _paused;
    bool private _reentrancyGuardEntered;

    address public allocationProvider;
    SaleDetails public saleDetails;
    SaleTimes public saleTimes;

    address public usdToken;

    address public saleClaimAddress;
    address public feeClaimAddress;

    mapping(address => uint256) private _depositBalances;
    address[] private _depositBalanceKeys;
    mapping(address => bool) private _depositBalanceExists;

    mapping(address => uint256) private _creditDepositBalances;
    mapping(address => uint256) private _publicSaleDepositBalances;

    address[] private _participants;
    mapping(address => bool) private _isParticipant;

    mapping(bytes32 => mapping(address => bool)) private _roles;

    bytes32 private _domainSeparatorV4;

    modifier onlyRole(bytes32 role, address sender) {
        require(hasRole(role, sender), "Unauthorized");
        _;
    }

    modifier whenNotPaused() {
        require(!_paused, "Paused");
        _;
    }

    modifier nonReentrant() {
        require(!_reentrancyGuardEntered, "Reentrancy");
        _reentrancyGuardEntered = true;
        _;
        _reentrancyGuardEntered = false;
    }

    modifier onlyDuringRegisteration() {
        require(
            block.timestamp >= saleTimes.registerStart,
            "Registration not started"
        );
        require(
            block.timestamp <= saleTimes.registerEnd,
            "Registration ended"
        );
        _;
    }

    function _grantRole(bytes32 role, address account) internal {
        _roles[role][account] = true;
    }

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return _roles[role][account];
    }

    function _pause() internal {
        _paused = true;
    }

    function _unpause() internal {
        _paused = false;
    }

    function setSaleCap(uint256 _totalSaleValueCap, address sender) external onlyRole(DEFAULT_ADMIN_ROLE, sender) {
        saleDetails.totalSaleValueCap = _totalSaleValueCap;
    }

    function setFees(
        uint8 _stakingRoundFee,
        uint8 _publicRoundFee,
        uint8 _fcsfRoundFee,
        address sender
    ) external onlyRole(DEFAULT_ADMIN_ROLE, sender) {
        STAKING_ROUND_FEE = _stakingRoundFee;
        PUBLIC_ROUND_FEE = _publicRoundFee;
        FCFS_ROUND_FEE = _fcsfRoundFee;
    }

    function setPublicRoundMultiplier(
        uint8 _nom,
        uint8 _denom,
        address sender
    ) external onlyRole(DEFAULT_ADMIN_ROLE, sender) {
        saleDetails.nom = _nom;
        saleDetails.denom = _denom;
    }

    function activateFCFS(address sender) external onlyRole(DEFAULT_ADMIN_ROLE, sender) {
        require(!isFcfs, "Already FCFS");
        require(
            saleTimes.publicRoundStart < block.timestamp,
            "Public round not started"
        );
        isFcfs = true;
    }

    function deactivateFCFS(address sender) external onlyRole(DEFAULT_ADMIN_ROLE, sender) {
        require(isFcfs, "Not FCFS");
        isFcfs = false;
    }

    function pause(address sender) external onlyRole(DEFAULT_ADMIN_ROLE, sender) {
        _pause();
    }

    function unpause(address sender) external onlyRole(DEFAULT_ADMIN_ROLE, sender) {
        _unpause();
    }

    function setRegisterFee(uint256 _registerFee, address sender) external onlyRole(DEFAULT_ADMIN_ROLE, sender) {
        saleDetails.registerFee = _registerFee;
    }

    function setStakingAmounts(
        address _stakingAmounts,
        uint256 _minStake,
        address sender
    ) external onlyRole(DEFAULT_ADMIN_ROLE, sender) {
        require(
            _stakingAmounts != address(0),
            "Zero staking amounts"
        );
        saleDetails.stakingAmounts = _stakingAmounts;
        saleDetails.minStake = _minStake;
    }

    function updateAllocationProvider(
        address _allocationProvider,
        address sender
    ) external onlyRole(DEFAULT_ADMIN_ROLE, sender) {
        require(
            _allocationProvider != address(0),
            "Zero allocation provider"
        );
        allocationProvider = _allocationProvider;
    }

    function updateTimes(SaleTimes memory _saleTimes, address sender) external onlyRole(DEFAULT_ADMIN_ROLE, sender) {
        require(_saleStatus == SaleStatus.NOT_FINALIZED, "Already finalized");
        require(
            _saleTimes.registerStart < _saleTimes.registerEnd &&
                _saleTimes.stakingRoundStart < _saleTimes.stakingRoundEnd &&
                _saleTimes.publicRoundStart < _saleTimes.publicRoundEnd,
            "Invalid times"
        );
        require(
            _saleTimes.registerEnd < _saleTimes.stakingRoundStart &&
                _saleTimes.stakingRoundEnd < _saleTimes.publicRoundStart,
            "Invalid time order"
        );

        saleTimes = _saleTimes;
    }

    function setPublicSaleCap(uint256 _publicSaleDepositCap, address sender) external onlyRole(DEFAULT_ADMIN_ROLE, sender) {
        require(_publicSaleDepositCap > 0, "Zero cap");
        saleDetails.publicSaleDepositCap = _publicSaleDepositCap;
    }

    function updateSaleClaimAddress(address _newAddress, address sender) external onlyRole(DEFAULT_ADMIN_ROLE, sender) {
        require(_newAddress != address(0), "Zero address");
        saleClaimAddress = _newAddress;
    }

    function updateFeeClaimAddress(address _newAddress, address sender) external onlyRole(DEFAULT_ADMIN_ROLE, sender) {
        require(_newAddress != address(0), "Zero address");
        feeClaimAddress = _newAddress;
    }

    function register(
        uint256 _timestamp,
        bytes memory _signature,
        address sender
    ) external whenNotPaused onlyDuringRegisteration {
        require(
            block.timestamp <= _timestamp + max_signature_delay,
            "Signature expired"
        );
        require(verify(sender, _timestamp, _signature), "Invalid signature");
        require(!isRegistered(sender), "Already registered");

        _addParticipant(sender);

        emit Registered(sender);
    }

    function adminRegister(address _user, address sender) external onlyRole(DEFAULT_ADMIN_ROLE, sender) whenNotPaused {
        require(!isRegistered(_user), "Already registered");
        _addParticipant(_user);
        emit Registered(_user);
    }

    function batchAdminRegister(
        address[] memory _users,
        address sender
    ) external onlyRole(DEFAULT_ADMIN_ROLE, sender) whenNotPaused {
        for (uint256 i = 0; i < _users.length; i++) {
            if (!isRegistered(_users[i])) {
                _addParticipant(_users[i]);
                emit Registered(_users[i]);
            }
        }
    }

    function _addParticipant(address account) internal {
        if (!_isParticipant[account]) {
            _isParticipant[account] = true;
            _participants.push(account);
        }
    }

    function deposit(
        uint256 _amount,
        uint256 _timestamp,
        bytes memory _signature,
        address sender
    ) external nonReentrant whenNotPaused {
        require(
            block.timestamp <= _timestamp + max_signature_delay,
            "Signature expired"
        );
        require(verify(sender, _timestamp, _signature), "Invalid signature");
        require(_amount > 0, "Zero amount");
        require(
            (isStakingRound() && isRegistered(sender)) || isPublicRound(),
            "Invalid round"
        );
        uint256 depositableAmount = depositableOf(sender);
        require(depositableAmount > 0, "No depositable amount");

        uint256 fee;
        if (isPublicRound()) {
            require(
                _publicSaleDepositBalances[sender] + _amount <=
                    saleDetails.publicSaleDepositCap,
                "Exceeds public cap"
            );
            if (_amount > depositableAmount) {
                _amount = depositableAmount;
            }
            if (isFcfs) {
                require(
                    IStakingAmounts(saleDetails.stakingAmounts).stakedOf(sender) >= saleDetails.minStake,
                    "Insufficient stake"
                );
                fee = (_amount * FCFS_ROUND_FEE) / 100;
            } else {
                fee = (_amount * PUBLIC_ROUND_FEE) / 100;
            }
            _publicSaleDepositBalances[sender] += _amount;
            saleDetails.totalPublicSaleValue += _amount;
        } else {
            require(_amount <= depositableAmount, "Exceeds depositable");
            fee = (_amount * STAKING_ROUND_FEE) / 100;
        }

        if (!_depositBalanceExists[sender]) {
            _depositBalanceExists[sender] = true;
            _depositBalanceKeys.push(sender);
        }
        _depositBalances[sender] += _amount;

        saleDetails.totalSaleValue += _amount;
        if (isStakingRound()) {
            saleDetails.totalGuaranteedSaleValue += _amount;
        }
        IERC20(usdToken).safeTransferFrom(sender, saleClaimAddress, _amount);
        if (fee > 0) {
            require(
                IERC20(usdToken).balanceOf(sender) >= fee,
                "Insufficient balance for fee"
            );
            IERC20(usdToken).safeTransferFrom(sender, feeClaimAddress, fee);
        }
        emit Deposit(sender, _amount);
    }

    function participantCount() external view returns (uint256) {
        return _participants.length;
    }

    function participantAt(uint256 index) external view returns (address) {
        require(index < _participants.length, "Index out of bounds");
        return _participants[index];
    }

    function participantsBetween(
        uint256 start,
        uint256 end
    ) external view returns (address[] memory) {
        require(start <= end, "Invalid range");
        require(end <= _participants.length, "End out of bounds");
        address[] memory _participantsArray = new address[](end - start);
        for (uint256 i = start; i < end; i++) {
            _participantsArray[i - start] = _participants[i];
        }
        return _participantsArray;
    }

    function totalSaleValue() external view returns (uint256) {
        return saleDetails.totalSaleValue;
    }

    function totalSaleValueCap() external view returns (uint256) {
        return saleDetails.totalSaleValueCap;
    }

    function publicSaleDepositedOf(address _account) external view returns (uint256) {
        return _publicSaleDepositBalances[_account];
    }

    function depositAmountWithFees(uint256 _amount) external view returns (uint256) {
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
        uint256 _start,
        uint256 _end
    ) external view returns (address[] memory, uint256[] memory) {
        if (_end > _depositBalanceKeys.length) {
            _end = _depositBalanceKeys.length;
        }
        require(_start < _end, "Invalid range");

        address[] memory addresses = new address[](_end - _start);
        uint256[] memory amounts = new uint256[](_end - _start);

        for (uint256 i = _start; i < _end; i++) {
            address _address = _depositBalanceKeys[i];
            addresses[i - _start] = _address;
            amounts[i - _start] = _depositBalances[_address];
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

    function depositedOf(address _account) public view returns (uint256) {
        return _depositBalances[_account];
    }

    function depositableOf(address _account) public view returns (uint256) {
        if (
            (isRegistered(_account) && isStakingRound()) ||
            (block.timestamp < saleTimes.stakingRoundStart)
        ) {
            return stakingRoundAllocationOf(_account);
        } else if (isPublicRound() && !isFcfs) {
            return publicRoundAllocationOf(_account);
        } else if (isPublicRound() && isFcfs) {
            return
                saleDetails.publicSaleDepositCap - _publicSaleDepositBalances[_account] <
                    saleDetails.totalSaleValueCap - saleDetails.totalSaleValue
                    ? saleDetails.publicSaleDepositCap - _publicSaleDepositBalances[_account]
                    : saleDetails.totalSaleValueCap - saleDetails.totalSaleValue;
        } else {
            return 0;
        }
    }

    function stakingRoundAllocationOf(address _account) public view returns (uint256) {
        return
            IAllocationProvider(allocationProvider).allocationOf(_account) - depositedOf(_account);
    }

    function getSaleNom() public view returns (uint256) {
        if (saleDetails.nom != 10) {
            return saleDetails.nom;
        } else {
            uint256 percentageSold = (saleDetails.totalGuaranteedSaleValue * 100) /
                saleDetails.totalSaleValueCap;

            return 100 - percentageSold;
        }
    }

    function publicRoundAllocationOf(address _account) public view returns (uint256) {
        uint256 alloc = (IAllocationProvider(allocationProvider).allocationOf(_account) *
            getSaleNom()) / saleDetails.denom;
        if (alloc > saleDetails.publicSaleDepositCap) {
            alloc = saleDetails.publicSaleDepositCap;
        }
        alloc = alloc - _publicSaleDepositBalances[_account];

        if (alloc > saleDetails.totalSaleValueCap - saleDetails.totalSaleValue) {
            alloc = saleDetails.totalSaleValueCap - saleDetails.totalSaleValue;
        }
        return alloc;
    }

    function _hashTypedDataV4(bytes32 structHash) internal view returns (bytes32) {
        return keccak256(abi.encodePacked("\x19\x01", _domainSeparatorV4, structHash));
    }

    function verify(
        address _address,
        uint256 _timestamp,
        bytes memory _signature
    ) internal view returns (bool) {
        bytes32 digest = _hashTypedDataV4(
            keccak256(
                abi.encode(
                    keccak256("Verify(address address,uint256 timestamp)"),
                    _address,
                    _timestamp
                )
            )
        );
        address signer = ECDSA.recover(digest, _signature);
        return hasRole(SIGNER, signer);
    }
}