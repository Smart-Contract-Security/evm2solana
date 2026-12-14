// SPDX-License-Identifier: BSD-3-Clause
pragma solidity 0.8.16;

import "solana";

interface IProjectSale {
    function register(uint256 _timestamp, bytes memory _signature) external payable;
    function deposit(uint256 _amount, uint256 _timestamp, bytes memory _signature) external;
    function depositAmountWithFees(uint256 _amount) external view returns (uint256);
    function isRegistered(address _account) external view returns (bool);
    function depositedOf(address _account) external view returns (uint256);
    function depositableOf(address _account) external view returns (uint256);
    function stakingRoundAllocationOf(address _account) external view returns (uint256);
    function publicRoundAllocationOf(address _account) external view returns (uint256);
}

interface IERC20 {
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function approve(address spender, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
    function totalSupply() external view returns (uint256);
    function allowance(address owner, address spender) external view returns (uint256);
}

interface IERC20Metadata is IERC20 {
    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function decimals() external view returns (uint8);
}

interface IAllocationProvider {
    function allocationOf(address _account) external view returns (uint256);
}

interface IStakingAmounts {
    function stakedOf(address _account) external view returns (uint256);
}

library SafeMath {
    function add(uint256 a, uint256 b) internal pure returns (uint256) {
        uint256 c = a + b;
        require(c >= a, "overflow");
        return c;
    }

    function sub(uint256 a, uint256 b) internal pure returns (uint256) {
        require(b <= a, "underflow");
        return a - b;
    }

    function mul(uint256 a, uint256 b) internal pure returns (uint256) {
        if (a == 0) return 0;
        uint256 c = a * b;
        require(c / a == b, "overflow");
        return c;
    }

    function div(uint256 a, uint256 b) internal pure returns (uint256) {
        require(b > 0, "div by zero");
        return a / b;
    }
}

library SafeERC20 {
    function safeTransfer(IERC20 token, address to, uint256 value) internal {
        require(token.transfer(to, value), "transfer failed");
    }

    function safeTransferFrom(IERC20 token, address from, address to, uint256 value) internal {
        require(token.transferFrom(from, to, value), "transferFrom failed");
    }
}

library EnumerableMap {
    struct AddressToUintMap {
        address[] _keys;
        mapping(address => uint256) _values;
        mapping(address => bool) _contains;
    }

    function set(AddressToUintMap storage map, address key, uint256 value) internal {
        if (!map._contains[key]) {
            map._keys.push(key);
            map._contains[key] = true;
        }
        map._values[key] = value;
    }

    function tryGet(AddressToUintMap storage map, address key) internal view returns (bool, uint256) {
        if (map._contains[key]) {
            return (true, map._values[key]);
        }
        return (false, 0);
    }

    function get(AddressToUintMap storage map, address key) internal view returns (uint256) {
        require(map._contains[key], "not found");
        return map._values[key];
    }

    function length(AddressToUintMap storage map) internal view returns (uint256) {
        return map._keys.length;
    }

    function at(AddressToUintMap storage map, uint256 index) internal view returns (address, uint256) {
        require(index < map._keys.length, "index out of bounds");
        address key = map._keys[index];
        return (key, map._values[key]);
    }
}

library EnumerableSet {
    struct AddressSet {
        address[] _values;
        mapping(address => bool) _contains;
    }

    function add(AddressSet storage set, address value) internal {
        if (!set._contains[value]) {
            set._values.push(value);
            set._contains[value] = true;
        }
    }

    function remove(AddressSet storage set, address value) internal {
        if (set._contains[value]) {
            set._contains[value] = false;
            for (uint256 i = 0; i < set._values.length; i++) {
                if (set._values[i] == value) {
                    set._values[i] = set._values[set._values.length - 1];
                    set._values.pop();
                    break;
                }
            }
        }
    }

    function contains(AddressSet storage set, address value) internal view returns (bool) {
        return set._contains[value];
    }

    function length(AddressSet storage set) internal view returns (uint256) {
        return set._values.length;
    }

    function at(AddressSet storage set, uint256 index) internal view returns (address) {
        require(index < set._values.length, "index out of bounds");
        return set._values[index];
    }
}

abstract contract Context {
    function _msgSender() internal view virtual returns (address) {
        return tx.accounts.signer.key;
    }
}

abstract contract AccessControl is Context {
    struct RoleData {
        mapping(address => bool) members;
    }

    mapping(bytes32 => RoleData) private _roles;
    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;

    modifier onlyRole(bytes32 role) {
        require(hasRole(role, _msgSender()), "not authorized");
        _;
    }

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return _roles[role].members[account];
    }

    function _grantRole(bytes32 role, address account) internal {
        _roles[role].members[account] = true;
    }

    function _revokeRole(bytes32 role, address account) internal {
        _roles[role].members[account] = false;
    }
}

abstract contract Pausable is Context {
    bool private _paused;

    modifier whenNotPaused() {
        require(!_paused, "paused");
        _;
    }

    modifier whenPaused() {
        require(_paused, "not paused");
        _;
    }

    function paused() public view returns (bool) {
        return _paused;
    }

    function _pause() internal whenNotPaused {
        _paused = true;
    }

    function _unpause() internal whenPaused {
        _paused = false;
    }
}

abstract contract ReentrancyGuard {
    bool private _entered;

    modifier nonReentrant() {
        require(!_entered, "reentrant");
        _entered = true;
        _;
        _entered = false;
    }
}

abstract contract EIP712 {
    bytes32 private _HASHED_NAME;
    bytes32 private _HASHED_VERSION;

    constructor(string memory name, string memory version) {
        _HASHED_NAME = keccak256(bytes(name));
        _HASHED_VERSION = keccak256(bytes(version));
    }

    function _hashTypedDataV4(bytes32 structHash) internal view returns (bytes32) {
        return keccak256(abi.encodePacked("\x19\x01", _HASHED_NAME, _HASHED_VERSION, structHash));
    }
}

library ECDSA {
    function recover(bytes32 hash, bytes memory signature) internal pure returns (address) {
        require(signature.length == 65, "invalid signature length");
        bytes32 r;
        bytes32 s;
        uint8 v;
        assembly {
            r := mload(add(signature, 32))
            s := mload(add(signature, 64))
            v := byte(0, mload(add(signature, 96)))
        }
        require(v == 27 || v == 28, "invalid v");
        return ecrecover(hash, v, r, s);
    }
}

contract ProjectSale is IProjectSale, ReentrancyGuard, Pausable, AccessControl, EIP712 {
    using SafeMath for uint256;
    using SafeERC20 for IERC20;
    using SafeERC20 for IERC20Metadata;
    using EnumerableMap for EnumerableMap.AddressToUintMap;
    using EnumerableSet for EnumerableSet.AddressSet;

    bytes32 public constant SIGNER = keccak256("SIGNER");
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

    SaleStatus private _saleStatus;
    uint8 public FCFS_ROUND_FEE = 0;
    uint8 public PUBLIC_ROUND_FEE = 0;
    uint8 public STAKING_ROUND_FEE = 0;

    bool public isFcfs = false;

    address public allocationProvider;
    SaleDetails public saleDetails;
    SaleTimes public saleTimes;

    address public immutable usdToken;

    address public saleClaimAddress;
    address public feeClaimAddress;

    EnumerableMap.AddressToUintMap private _depositBalances;
    EnumerableMap.AddressToUintMap private _creditDepositBalances;
    mapping(address => uint256) private _publicSaleDepositBalances;

    EnumerableSet.AddressSet private _participants;

    modifier onlyDuringRegisteration() {
        require(
            block.timestamp >= saleTimes.registerStart,
            "registration not started"
        );
        require(
            block.timestamp <= saleTimes.registerEnd,
            "registration ended"
        );
        _;
    }

    constructor(
        SaleTimes memory _saleTimes,
        address _allocationProvider,
        address _usdToken,
        uint256 _projectTokenPrice,
        uint256 _projectTokenAmount,
        uint256 _totalSaleValueCap,
        address _saleClaimAddress,
        address _feeClaimAddress,
        address _stakingAmounts
    ) EIP712(SIGNING_DOMAIN, SIGNATURE_VERSION) {
        require(
            _saleTimes.registerStart < _saleTimes.registerEnd,
            "invalid register times"
        );
        require(
            _saleTimes.registerEnd < _saleTimes.stakingRoundStart,
            "invalid staking start"
        );
        require(
            _saleTimes.stakingRoundStart < _saleTimes.stakingRoundEnd,
            "invalid staking times"
        );
        require(
            _saleTimes.stakingRoundEnd < _saleTimes.publicRoundStart,
            "invalid public start"
        );
        require(
            _saleTimes.publicRoundStart < _saleTimes.publicRoundEnd,
            "invalid public times"
        );
        require(
            (_projectTokenPrice * _projectTokenAmount) / (10 ** 18) == _totalSaleValueCap,
            "invalid cap"
        );
        require(
            address(_allocationProvider) != address(0),
            "invalid allocation provider"
        );
        require(
            _stakingAmounts != address(0),
            "invalid staking amounts"
        );

        saleTimes = _saleTimes;
        usdToken = _usdToken;
        saleDetails.totalSaleValueCap = _totalSaleValueCap;
        saleDetails.projectTokenPrice = _projectTokenPrice;
        saleDetails.projectTokenAmount = _projectTokenAmount;
        saleDetails.publicSaleDepositCap = 15000 * (10 ** IERC20Metadata(_usdToken).decimals());
        saleDetails.stakingAmounts = _stakingAmounts;
        _saleStatus = SaleStatus.NOT_FINALIZED;

        allocationProvider = _allocationProvider;

        feeClaimAddress = _feeClaimAddress;
        saleClaimAddress = _saleClaimAddress;
        saleDetails.nom = 10;
        saleDetails.denom = 40;

        _grantRole(DEFAULT_ADMIN_ROLE, _msgSender());
        _grantRole(SIGNER, _msgSender());
    }

    function setSaleCap(uint256 _totalSaleValueCap) external onlyRole(DEFAULT_ADMIN_ROLE) {
        saleDetails.totalSaleValueCap = _totalSaleValueCap;
    }

    function setFees(
        uint8 _stakingRoundFee,
        uint8 _publicRoundFee,
        uint8 _fcsfRoundFee
    ) external onlyRole(DEFAULT_ADMIN_ROLE) {
        STAKING_ROUND_FEE = _stakingRoundFee;
        PUBLIC_ROUND_FEE = _publicRoundFee;
        FCFS_ROUND_FEE = _fcsfRoundFee;
    }

    function setPublicRoundMultiplier(
        uint8 _nom,
        uint8 _denom
    ) external onlyRole(DEFAULT_ADMIN_ROLE) {
        saleDetails.nom = _nom;
        saleDetails.denom = _denom;
    }

    function activateFCFS() external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(!isFcfs, "already fcfs");
        require(
            saleTimes.publicRoundStart < block.timestamp,
            "public round not started"
        );
        isFcfs = true;
    }

    function deactivateFCFS() external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(isFcfs, "not fcfs");
        isFcfs = false;
    }

    function pause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _pause();
    }

    function unpause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _unpause();
    }

    function setRegisterFee(uint256 _registerFee) external onlyRole(DEFAULT_ADMIN_ROLE) {
        saleDetails.registerFee = _registerFee;
    }

    function setStakingAmounts(
        address _stakingAmounts,
        uint256 _minStake
    ) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(
            address(_stakingAmounts) != address(0),
            "invalid staking amounts"
        );
        saleDetails.stakingAmounts = _stakingAmounts;
        saleDetails.minStake = _minStake;
    }

    function updateAllocationProvider(
        address _allocationProvider
    ) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(
            _allocationProvider != address(0),
            "invalid allocation provider"
        );
        allocationProvider = _allocationProvider;
    }

    function updateTimes(SaleTimes memory _saleTimes) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(_saleStatus == SaleStatus.NOT_FINALIZED, "already finalized");
        require(
            _saleTimes.registerStart < _saleTimes.registerEnd &&
                _saleTimes.stakingRoundStart < _saleTimes.stakingRoundEnd &&
                _saleTimes.publicRoundStart < _saleTimes.publicRoundEnd,
            "invalid times"
        );
        require(
            _saleTimes.registerEnd < _saleTimes.stakingRoundStart &&
                _saleTimes.stakingRoundEnd < _saleTimes.publicRoundStart,
            "invalid sequence"
        );

        saleTimes = _saleTimes;
    }

    function setPublicSaleCap(uint256 _publicSaleDepositCap) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(_publicSaleDepositCap > 0, "invalid cap");
        saleDetails.publicSaleDepositCap = _publicSaleDepositCap;
    }

    function updateSaleClaimAddress(address _newAddress) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(_newAddress != address(0), "invalid address");
        saleClaimAddress = _newAddress;
    }

    function updateFeeClaimAddress(address _newAddress) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(_newAddress != address(0), "invalid address");
        feeClaimAddress = _newAddress;
    }

    function register(
        uint256 _timestamp,
        bytes memory _signature
    ) external payable override whenNotPaused onlyDuringRegisteration {
        require(
            block.timestamp <= _timestamp + max_signature_delay,
            "signature expired"
        );
        require(verify(_msgSender(), _timestamp, _signature), "invalid signature");
        require(!isRegistered(_msgSender()), "already registered");
        require(msg.value >= saleDetails.registerFee, "insufficient fee");

        _participants.add(_msgSender());
        if (saleDetails.registerFee > 0) {
            (bool sent, ) = payable(feeClaimAddress).call{value: saleDetails.registerFee}("");
            require(sent, "fee transfer failed");
        }

        uint256 refundAmount = msg.value - saleDetails.registerFee;
        if (refundAmount > 0) {
            (bool refundSuccess, ) = _msgSender().call{value: refundAmount}("");
            require(refundSuccess, "refund failed");
        }
        emit Registered(_msgSender());
    }

    function adminRegister(address _user) external onlyRole(DEFAULT_ADMIN_ROLE) whenNotPaused {
        require(!isRegistered(_user), "already registered");
        _participants.add(_user);
        emit Registered(_user);
    }

    function batchAdminRegister(
        address[] memory _users
    ) external onlyRole(DEFAULT_ADMIN_ROLE) whenNotPaused {
        for (uint256 i = 0; i < _users.length; i++) {
            if (!isRegistered(_users[i])) {
                _participants.add(_users[i]);
                emit Registered(_users[i]);
            }
        }
    }

    function deposit(
        uint256 _amount,
        uint256 _timestamp,
        bytes memory _signature
    ) external override nonReentrant whenNotPaused {
        require(
            block.timestamp <= _timestamp + max_signature_delay,
            "signature expired"
        );
        require(verify(_msgSender(), _timestamp, _signature), "invalid signature");
        require(_amount > 0, "amount must be positive");
        require(
            (isStakingRound() && isRegistered(_msgSender())) || isPublicRound(),
            "not in deposit period"
        );
        uint256 depositableAmount = depositableOf(_msgSender());
        require(depositableAmount > 0, "nothing depositable");

        uint256 fee;
        if (isPublicRound()) {
            require(
                _publicSaleDepositBalances[_msgSender()] + _amount <=
                    saleDetails.publicSaleDepositCap,
                "public cap exceeded"
            );
            if (_amount > depositableAmount) {
                _amount = depositableAmount;
            }
            if (isFcfs) {
                require(
                    IStakingAmounts(saleDetails.stakingAmounts).stakedOf(_msgSender()) >= saleDetails.minStake,
                    "insufficient stake"
                );
                fee = (_amount * FCFS_ROUND_FEE) / 100;
            } else {
                fee = (_amount * PUBLIC_ROUND_FEE) / 100;
            }
            _publicSaleDepositBalances[_msgSender()] += _amount;
            saleDetails.totalPublicSaleValue += _amount;
        } else {
            require(_amount <= depositableAmount, "amount exceeds allocation");
            fee = (_amount * STAKING_ROUND_FEE) / 100;
        }

        (bool found, uint256 _deposited) = _depositBalances.tryGet(_msgSender());
        if (found) {
            _depositBalances.set(_msgSender(), _deposited + _amount);
        } else {
            _depositBalances.set(_msgSender(), _amount);
        }

        saleDetails.totalSaleValue += _amount;
        if (isStakingRound()) {
            saleDetails.totalGuaranteedSaleValue += _amount;
        }
        IERC20(usdToken).safeTransferFrom(_msgSender(), saleClaimAddress, _amount);
        if (fee > 0) {
            require(
                IERC20(usdToken).balanceOf(_msgSender()) >= fee,
                "insufficient balance for fee"
            );
            IERC20(usdToken).safeTransferFrom(_msgSender(), feeClaimAddress, fee);
        }
        emit Deposit(_msgSender(), _amount);
    }

    function participantCount() external view returns (uint256) {
        return _participants.length();
    }

    function participantAt(uint256 index) external view returns (address) {
        require(index < _participants.length(), "index out of bounds");
        return _participants.at(index);
    }

    function participantsBetween(
        uint256 start,
        uint256 end
    ) external view returns (address[] memory) {
        require(start <= end, "invalid range");
        require(end <= _participants.length(), "end out of bounds");
        address[] memory _participantsArray = new address[](end - start);
        for (uint256 i = start; i < end; i++) {
            _participantsArray[i - start] = _participants.at(i);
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

    function depositAmountWithFees(uint256 _amount) external view override returns (uint256) {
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
        if (_end > _depositBalances.length()) {
            _end = _depositBalances.length();
        }
        require(_start < _end, "invalid range");

        address[] memory addresses = new address[](_end - _start);
        uint256[] memory amounts = new uint256[](_end - _start);

        for (uint256 i = _start; i < _end; i++) {
            (address _address, uint256 _amount) = _depositBalances.at(i);
            addresses[i - _start] = _address;
            amounts[i - _start] = _amount;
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

    function isRegistered(address _account) public view override returns (bool) {
        return _participants.contains(_account);
    }

    function depositedOf(address _account) public view override returns (uint256) {
        (bool success, uint256 _deposited) = _depositBalances.tryGet(_account);
        if (success) {
            return _deposited;
        }
        return 0;
    }

    function depositableOf(address _account) public view override returns (uint256) {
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

    function stakingRoundAllocationOf(address _account) public view override returns (uint256) {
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

    function publicRoundAllocationOf(address _account) public view override returns (uint256) {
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

    event Registered(address indexed account);
    event Deposit(address indexed account, uint256 amount);
}