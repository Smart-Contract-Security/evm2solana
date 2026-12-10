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

library SafeMath {
    function add(uint256 a, uint256 b) internal pure returns (uint256) {
        uint256 c = a + b;
        require(c >= a, "SafeMath: addition overflow");
        return c;
    }
    function sub(uint256 a, uint256 b) internal pure returns (uint256) {
        require(b <= a, "SafeMath: subtraction overflow");
        return a - b;
    }
    function mul(uint256 a, uint256 b) internal pure returns (uint256) {
        if (a == 0) return 0;
        uint256 c = a * b;
        require(c / a == b, "SafeMath: multiplication overflow");
        return c;
    }
    function div(uint256 a, uint256 b) internal pure returns (uint256) {
        require(b > 0, "SafeMath: division by zero");
        return a / b;
    }
}

library SafeERC20 {
    using SafeMath for uint256;

    function safeTransfer(IERC20 token, address to, uint256 value) internal {
        require(token.transfer(to, value), "SafeERC20: transfer failed");
    }

    function safeTransferFrom(IERC20 token, address from, address to, uint256 value) internal {
        require(token.transferFrom(from, to, value), "SafeERC20: transferFrom failed");
    }

    function safeApprove(IERC20 token, address spender, uint256 value) internal {
        require(token.approve(spender, value), "SafeERC20: approve failed");
    }
}

library Address {
    function isContract(address account) internal view returns (bool) {
        uint256 size;
        assembly { size := extcodesize(account) }
        return size > 0;
    }
    function sendValue(address payable recipient, uint256 amount) internal {
        require(address(this).balance >= amount, "Address: insufficient balance");
        (bool success, ) = recipient.call{value: amount}("");
        require(success, "Address: unable to send value");
    }
    function functionCall(address target, bytes memory data) internal returns (bytes memory) {
        return functionCall(target, data, "Address: low-level call failed");
    }
    function functionCall(address target, bytes memory data, string memory errorMessage) internal returns (bytes memory) {
        return functionCallWithValue(target, data, 0, errorMessage);
    }
    function functionCallWithValue(address target, bytes memory data, uint256 value, string memory errorMessage) internal returns (bytes memory) {
        require(address(this).balance >= value, "Address: insufficient balance for call");
        require(isContract(target), "Address: call to non-contract");
        (bool success, bytes memory returndata) = target.call{value: value}(data);
        return verifyCallResult(success, returndata, errorMessage);
    }
    function verifyCallResult(bool success, bytes memory returndata, string memory errorMessage) internal pure returns (bytes memory) {
        if (success) {
            return returndata;
        } else {
            if (returndata.length > 0) {
                assembly {
                    let returndata_size := mload(returndata)
                    revert(add(32, returndata), returndata_size)
                }
            } else {
                revert(errorMessage);
            }
        }
    }
}

library ECDSA {
    enum RecoverError { NoError, InvalidSignature, InvalidSignatureLength, InvalidSignatureS, InvalidSignatureV }

    function tryRecover(bytes32 hash, bytes memory signature) internal pure returns (address, RecoverError) {
        if (signature.length == 65) {
            bytes32 r;
            bytes32 s;
            uint8 v;
            assembly {
                r := mload(add(signature, 0x20))
                s := mload(add(signature, 0x40))
                v := byte(0, mload(add(signature, 0x60)))
            }
            return tryRecover(hash, v, r, s);
        }
        return (address(0), RecoverError.InvalidSignatureLength);
    }

    function recover(bytes32 hash, bytes memory signature) internal pure returns (address) {
        (address recovered, RecoverError error) = tryRecover(hash, signature);
        require(error == RecoverError.NoError, "ECDSA: invalid signature");
        return recovered;
    }

    function tryRecover(bytes32 hash, uint8 v, bytes32 r, bytes32 s) internal pure returns (address, RecoverError) {
        address signer = ecrecover(hash, v, r, s);
        if (signer == address(0)) {
            return (address(0), RecoverError.InvalidSignature);
        }
        return (signer, RecoverError.NoError);
    }

    function recover(bytes32 hash, uint8 v, bytes32 r, bytes32 s) internal pure returns (address) {
        (address recovered, RecoverError error) = tryRecover(hash, v, r, s);
        require(error == RecoverError.NoError, "ECDSA: invalid signature");
        return recovered;
    }

    function toEthSignedMessageHash(bytes32 hash) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", hash));
    }
}

abstract contract EIP712 {
    bytes32 private immutable _CACHED_DOMAIN_SEPARATOR;
    bytes32 private immutable _HASHED_NAME;
    bytes32 private immutable _HASHED_VERSION;
    bytes32 private constant _TYPE_HASH = keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)");

    constructor(string memory name, string memory version) {
        _HASHED_NAME = keccak256(bytes(name));
        _HASHED_VERSION = keccak256(bytes(version));
        _CACHED_DOMAIN_SEPARATOR = _buildDomainSeparator();
    }

    function _domainSeparatorV4() internal view returns (bytes32) {
        return _buildDomainSeparator();
    }

    function _buildDomainSeparator() private view returns (bytes32) {
        return keccak256(abi.encode(_TYPE_HASH, _HASHED_NAME, _HASHED_VERSION, block.chainid, address(this)));
    }

    function _hashTypedDataV4(bytes32 structHash) internal view returns (bytes32) {
        return ECDSA.toEthSignedMessageHash(keccak256(abi.encodePacked("\x19\x01", _domainSeparatorV4(), structHash)));
    }
}

abstract contract Context {
    function _msgSender() internal view virtual returns (address) {
        return msg.sender;
    }
    function _msgData() internal view virtual returns (bytes calldata) {
        return msg.data;
    }
}

abstract contract Pausable is Context {
    event Paused(address account);
    event Unpaused(address account);
    bool private _paused;

    constructor() {
        _paused = false;
    }

    function paused() public view virtual returns (bool) {
        return _paused;
    }

    modifier whenNotPaused() {
        require(!paused(), "Pausable: paused");
        _;
    }

    modifier whenPaused() {
        require(paused(), "Pausable: not paused");
        _;
    }

    function _pause() internal virtual whenNotPaused {
        _paused = true;
        emit Paused(_msgSender());
    }

    function _unpause() internal virtual whenPaused {
        _paused = false;
        emit Unpaused(_msgSender());
    }
}

abstract contract ReentrancyGuard {
    uint256 private constant _NOT_ENTERED = 1;
    uint256 private constant _ENTERED = 2;
    uint256 private _status;

    constructor() {
        _status = _NOT_ENTERED;
    }

    modifier nonReentrant() {
        require(_status != _ENTERED, "ReentrancyGuard: reentrant call");
        _status = _ENTERED;
        _;
        _status = _NOT_ENTERED;
    }
}

abstract contract AccessControl is Context {
    event RoleAdminChanged(bytes32 indexed role, bytes32 indexed previousAdminRole, bytes32 indexed newAdminRole);
    event RoleGranted(bytes32 indexed role, address indexed account, address indexed sender);
    event RoleRevoked(bytes32 indexed role, address indexed account, address indexed sender);

    mapping(bytes32 => mapping(address => bool)) private _roles;
    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;

    modifier onlyRole(bytes32 role) {
        require(hasRole(role, _msgSender()), "AccessControl: unauthorized");
        _;
    }

    function hasRole(bytes32 role, address account) public view virtual returns (bool) {
        return _roles[role][account];
    }

    function getRoleAdmin(bytes32 role) public view virtual returns (bytes32) {
        return DEFAULT_ADMIN_ROLE;
    }

    function grantRole(bytes32 role, address account) public virtual onlyRole(getRoleAdmin(role)) {
        _grantRole(role, account);
    }

    function revokeRole(bytes32 role, address account) public virtual onlyRole(getRoleAdmin(role)) {
        _revokeRole(role, account);
    }

    function renounceRole(bytes32 role, address account) public virtual {
        require(account == _msgSender(), "AccessControl: can only renounce own roles");
        _revokeRole(role, account);
    }

    function _setupRole(bytes32 role, address account) internal virtual {
        _grantRole(role, account);
    }

    function _grantRole(bytes32 role, address account) internal virtual {
        if (!hasRole(role, account)) {
            _roles[role][account] = true;
            emit RoleGranted(role, account, _msgSender());
        }
    }

    function _revokeRole(bytes32 role, address account) internal virtual {
        if (hasRole(role, account)) {
            _roles[role][account] = false;
            emit RoleRevoked(role, account, _msgSender());
        }
    }
}

struct EnumerableSetEntry {
    address key;
    bool exists;
}

library EnumerableSet {
    struct AddressSet {
        EnumerableSetEntry[] entries;
        mapping(address => uint256) indexes;
    }

    function add(AddressSet storage set, address value) internal returns (bool) {
        if (!contains(set, value)) {
            set.entries.push(EnumerableSetEntry({key: value, exists: true}));
            set.indexes[value] = set.entries.length;
            return true;
        }
        return false;
    }

    function remove(AddressSet storage set, address value) internal returns (bool) {
        if (contains(set, value)) {
            uint256 idx = set.indexes[value] - 1;
            set.entries[idx].exists = false;
            delete set.indexes[value];
            return true;
        }
        return false;
    }

    function contains(AddressSet storage set, address value) internal view returns (bool) {
        return set.indexes[value] > 0 && set.entries[set.indexes[value] - 1].exists;
    }

    function length(AddressSet storage set) internal view returns (uint256) {
        uint256 count = 0;
        for (uint256 i = 0; i < set.entries.length; i++) {
            if (set.entries[i].exists) count++;
        }
        return count;
    }

    function at(AddressSet storage set, uint256 index) internal view returns (address) {
        uint256 count = 0;
        for (uint256 i = 0; i < set.entries.length; i++) {
            if (set.entries[i].exists) {
                if (count == index) return set.entries[i].key;
                count++;
            }
        }
        revert("EnumerableSet: index out of bounds");
    }
}

struct MapEntry {
    address key;
    uint256 value;
    bool exists;
}

library EnumerableMap {
    struct AddressToUintMap {
        MapEntry[] entries;
        mapping(address => uint256) indexes;
    }

    function set(AddressToUintMap storage map, address key, uint256 value) internal returns (bool) {
        if (map.indexes[key] > 0 && map.entries[map.indexes[key] - 1].exists) {
            map.entries[map.indexes[key] - 1].value = value;
            return false;
        } else {
            map.entries.push(MapEntry({key: key, value: value, exists: true}));
            map.indexes[key] = map.entries.length;
            return true;
        }
    }

    function remove(AddressToUintMap storage map, address key) internal returns (bool) {
        if (map.indexes[key] > 0 && map.entries[map.indexes[key] - 1].exists) {
            map.entries[map.indexes[key] - 1].exists = false;
            delete map.indexes[key];
            return true;
        }
        return false;
    }

    function contains(AddressToUintMap storage map, address key) internal view returns (bool) {
        return map.indexes[key] > 0 && map.entries[map.indexes[key] - 1].exists;
    }

    function length(AddressToUintMap storage map) internal view returns (uint256) {
        uint256 count = 0;
        for (uint256 i = 0; i < map.entries.length; i++) {
            if (map.entries[i].exists) count++;
        }
        return count;
    }

    function at(AddressToUintMap storage map, uint256 index) internal view returns (address, uint256) {
        uint256 count = 0;
        for (uint256 i = 0; i < map.entries.length; i++) {
            if (map.entries[i].exists) {
                if (count == index) return (map.entries[i].key, map.entries[i].value);
                count++;
            }
        }
        revert("EnumerableMap: index out of bounds");
    }

    function tryGet(AddressToUintMap storage map, address key) internal view returns (bool, uint256) {
        if (map.indexes[key] > 0 && map.entries[map.indexes[key] - 1].exists) {
            return (true, map.entries[map.indexes[key] - 1].value);
        }
        return (false, 0);
    }

    function get(AddressToUintMap storage map, address key) internal view returns (uint256) {
        (bool success, uint256 value) = tryGet(map, key);
        require(success, "EnumerableMap: nonexistent key");
        return value;
    }
}

@program_id("ProjectSa1e111111111111111111111111111111111111")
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
        IStakingAmounts stakingAmounts;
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

    IERC20Metadata public usdToken;

    address public saleClaimAddress;
    address public feeClaimAddress;

    EnumerableMap.AddressToUintMap private _depositBalances;
    EnumerableMap.AddressToUintMap private _creditDepositBalances;
    mapping(address => uint256) private _publicSaleDepositBalances;

    EnumerableSet.AddressSet private _participants;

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
    ) EIP712(SIGNING_DOMAIN, SIGNATURE_VERSION) {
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
            address(_allocationProvider) != address(0),
            "ProjectSale: allocation provider cannot be zero address"
        );
        require(
            _stakingAmounts != address(0),
            "ProjectSale: staking amounts cannot be zero address"
        );

        saleTimes = _saleTimes;
        usdToken = IERC20Metadata(_usdToken);
        saleDetails.totalSaleValueCap = _totalSaleValueCap;
        saleDetails.projectTokenPrice = _projectTokenPrice;
        saleDetails.projectTokenAmount = _projectTokenAmount;
        saleDetails.publicSaleDepositCap = 15000 * (10 ** uint256(usdToken.decimals()));
        saleDetails.stakingAmounts = IStakingAmounts(_stakingAmounts);
        _saleStatus = SaleStatus.NOT_FINALIZED;

        allocationProvider = _allocationProvider;

        feeClaimAddress = _feeClaimAddress;
        saleClaimAddress = _saleClaimAddress;
        saleDetails.nom = 10;
        saleDetails.denom = 40;

        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(SIGNER, msg.sender);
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
        require(!isFcfs, "ProjectSale: FCFS is already active");
        require(
            saleTimes.publicRoundStart < block.timestamp,
            "ProjectSale: Public round has not started yet"
        );
        isFcfs = true;
    }

    function deactivateFCFS() external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(isFcfs, "ProjectSale: FCFS is already inactive");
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
            "ProjectSale: staking amounts cannot be zero address"
        );
        saleDetails.stakingAmounts = IStakingAmounts(_stakingAmounts);
        saleDetails.minStake = _minStake;
    }

    function updateAllocationProvider(
        address _allocationProvider
    ) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(
            _allocationProvider != address(0),
            "ProjectSale: allocation provider cannot be zero address"
        );
        allocationProvider = _allocationProvider;
    }

    function updateTimes(SaleTimes memory _saleTimes) external onlyRole(DEFAULT_ADMIN_ROLE) {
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

    function setPublicSaleCap(uint256 _publicSaleDepositCap) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(_publicSaleDepositCap > 0, "ProjectSale: cap cannot be zero");
        saleDetails.publicSaleDepositCap = _publicSaleDepositCap;
    }

    function updateSaleClaimAddress(address _newAddress) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(_newAddress != address(0), "ProjectSale: address cannot be zero");
        saleClaimAddress = _newAddress;
    }

    function updateFeeClaimAddress(address _newAddress) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(_newAddress != address(0), "ProjectSale: address cannot be zero");
        feeClaimAddress = _newAddress;
    }

    function register(
        uint256 _timestamp,
        bytes memory _signature
    ) external payable override whenNotPaused onlyDuringRegisteration {
        require(
            block.timestamp <= _timestamp + max_signature_delay,
            "ProjectSalePro: signature expired"
        );
        require(verify(msg.sender, _timestamp, _signature), "ProjectSalePro: Invalid signature");
        require(!isRegistered(msg.sender), "ProjectSale: already registered");
        require(msg.value >= saleDetails.registerFee, "ProjectSale: insufficient fee");

        _participants.add(msg.sender);
        if (saleDetails.registerFee > 0) {
            (bool sent, ) = payable(feeClaimAddress).call{value: saleDetails.registerFee}("");
            require(sent, "Failed to send fee");
        }

        uint256 refundAmount = msg.value - saleDetails.registerFee;
        if (refundAmount > 0) {
            (bool refundSuccess, ) = msg.sender.call{value: refundAmount}("");
            require(refundSuccess, "Refund failed");
        }
        emit Registered(msg.sender);
    }

    function adminRegister(address _user) external onlyRole(DEFAULT_ADMIN_ROLE) whenNotPaused {
        require(!isRegistered(_user), "ProjectSale: already registered");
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
            "ProjectSalePro: signature expired"
        );
        require(verify(msg.sender, _timestamp, _signature), "ProjectSalePro: Invalid signature");
        require(_amount > 0, "ProjectSale: amount is zero");
        require(
            (isStakingRound() && isRegistered(msg.sender)) || isPublicRound(),
            "ProjectSale: not allowed to deposit"
        );
        uint256 depositableAmount = depositableOf(msg.sender);
        require(depositableAmount > 0, "ProjectSale: depositable amount is zero");

        uint256 fee;
        if (isPublicRound()) {
            require(
                _publicSaleDepositBalances[msg.sender] + _amount <=
                    saleDetails.publicSaleDepositCap,
                "ProjectSale: amount exceeds depositable amount"
            );
            if (_amount > depositableAmount) {
                _amount = depositableAmount;
            }
            if (isFcfs) {
                require(
                    saleDetails.stakingAmounts.stakedOf(msg.sender) >= saleDetails.minStake,
                    "ProjectSale: You do not have enough Staked FINC to participate in the Public Sale"
                );
                fee = (_amount * uint256(FCFS_ROUND_FEE)) / 100;
            } else {
                fee = (_amount * uint256(PUBLIC_ROUND_FEE)) / 100;
            }
            _publicSaleDepositBalances[msg.sender] += _amount;
            saleDetails.totalPublicSaleValue += _amount;
        } else {
            require(_amount <= depositableAmount, "ProjectSale: amount exceeds depositable amount");
            fee = (_amount * uint256(STAKING_ROUND_FEE)) / 100;
        }

        (bool found, uint256 _deposited) = _depositBalances.tryGet(msg.sender);
        if (found) {
            _depositBalances.set(msg.sender, _deposited + _amount);
        } else {
            _depositBalances.set(msg.sender, _amount);
        }

        saleDetails.totalSaleValue += _amount;
        if (isStakingRound()) {
            saleDetails.totalGuaranteedSaleValue += _amount;
        }
        usdToken.safeTransferFrom(msg.sender, saleClaimAddress, _amount);
        if (fee > 0) {
            require(
                usdToken.balanceOf(msg.sender) >= fee,
                "ProjectSale: insufficient balance for fee"
            );
            usdToken.safeTransferFrom(msg.sender, feeClaimAddress, fee);
        }
        emit Deposit(msg.sender, _amount);
    }

    function participantCount() external view returns (uint256) {
        return _participants.length();
    }

    function participantAt(uint256 index) external view returns (address) {
        require(index < _participants.length(), "ProjectSale: index out of bounds");
        return _participants.at(index);
    }

    function participantsBetween(
        uint256 start,
        uint256 end
    ) external view returns (address[] memory) {
        require(start <= end, "ProjectSale: start > end");
        require(end <= _participants.length(), "ProjectSale: index out of bounds");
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
            return (_amount * (100 + uint256(STAKING_ROUND_FEE))) / 100;
        }
        if (
            block.timestamp >= saleTimes.publicRoundStart &&
            block.timestamp <= saleTimes.publicRoundEnd
        ) {
            if (isFcfs) {
                return (_amount * (100 + uint256(FCFS_ROUND_FEE))) / 100;
            } else {
                return (_amount * (100 + uint256(PUBLIC_ROUND_FEE))) / 100;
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
        require(_start < _end, "Invalid start index");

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
}