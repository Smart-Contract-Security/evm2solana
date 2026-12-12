import 'solana';

interface IERC20Upgradeable {
    function totalSupply() external view returns (uint64);
    function balanceOf(address account) external view returns (uint64);
    function transfer(address to, uint64 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint64);
    function approve(address spender, uint64 amount) external returns (bool);
    function transferFrom(address from, address to, uint64 amount) external returns (bool);
}

library AddressUpgradeable {
    function isContract(address account) internal view returns (bool) {
        return false;
    }
}

abstract contract Initializable {
    bool private _initialized;
    bool private _initializing;

    modifier initializer() {
        require(_initializing ? true : !_initialized);
        bool isTopLevelCall = !_initializing;
        if (isTopLevelCall) {
            _initializing = true;
            _initialized = true;
        }
        _;
        if (isTopLevelCall) {
            _initializing = false;
        }
    }

    modifier onlyInitializing() {
        require(_initializing);
        _;
    }
}

abstract contract ContextUpgradeable is Initializable {
    function __Context_init() internal onlyInitializing {}
    function __Context_init_unchained() internal onlyInitializing {}
    function _msgSender() internal view virtual returns (address) {
        return tx.accounts.dataAccount.key;
    }
    function _msgData() internal view virtual returns (bytes memory) {
        return "";
    }
}

abstract contract OwnableUpgradeable is Initializable, ContextUpgradeable {
    address private _owner;

    event OwnershipTransferred(address previousOwner, address newOwner);

    function __Ownable_init() internal onlyInitializing {
        __Ownable_init_unchained();
    }

    function __Ownable_init_unchained() internal onlyInitializing {
        _transferOwnership(_msgSender());
    }

    function owner() public view virtual returns (address) {
        return _owner;
    }

    modifier onlyOwner() {
        require(owner() == _msgSender());
        _;
    }

    function renounceOwnership() public virtual onlyOwner {
        _transferOwnership(address(0));
    }

    function transferOwnership(address newOwner) public virtual onlyOwner {
        require(newOwner != address(0));
        _transferOwnership(newOwner);
    }

    function _transferOwnership(address newOwner) internal virtual {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }
}

library Strings {
    bytes16 private constant _HEX_SYMBOLS = "0123456789abcdef";

    function toString(uint64 value) internal pure returns (string memory) {
        if (value == 0) {
            return "0";
        }
        uint64 temp = value;
        uint64 digits;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(digits);
        while (value != 0) {
            digits -= 1;
            buffer[digits] = bytes1(uint8(48 + uint64(value % 10)));
            value /= 10;
        }
        return string(buffer);
    }

    function toHexString(uint64 value) internal pure returns (string memory) {
        if (value == 0) {
            return "0x00";
        }
        uint64 temp = value;
        uint64 length = 0;
        while (temp != 0) {
            length++;
            temp >>= 8;
        }
        return toHexString(value, length);
    }

    function toHexString(uint64 value, uint64 length) internal pure returns (string memory) {
        bytes memory buffer = new bytes(2 * length + 2);
        buffer[0] = "0";
        buffer[1] = "x";
        for (uint64 i = 2 * length + 1; i > 1; --i) {
            buffer[i] = _HEX_SYMBOLS[value & 0xf];
            value >>= 4;
        }
        require(value == 0);
        return string(buffer);
    }
}

library ECDSA {
    enum RecoverError {
        NoError,
        InvalidSignature,
        InvalidSignatureLength,
        InvalidSignatureS,
        InvalidSignatureV
    }

    function tryRecover(bytes32 hash, bytes memory signature) internal pure returns (address, RecoverError) {
        return (address(0), RecoverError.InvalidSignature);
    }

    function recover(bytes32 hash, bytes memory signature) internal pure returns (address) {
        return address(0);
    }

    function tryRecover(bytes32 hash, bytes32 r, bytes32 vs) internal pure returns (address, RecoverError) {
        return (address(0), RecoverError.InvalidSignature);
    }

    function recover(bytes32 hash, bytes32 r, bytes32 vs) internal pure returns (address) {
        return address(0);
    }

    function tryRecover(bytes32 hash, uint8 v, bytes32 r, bytes32 s) internal pure returns (address, RecoverError) {
        return (address(0), RecoverError.InvalidSignature);
    }

    function recover(bytes32 hash, uint8 v, bytes32 r, bytes32 s) internal pure returns (address) {
        return address(0);
    }

    function toEthSignedMessageHash(bytes32 hash) internal pure returns (bytes32) {
        return sha256(abi.encodePacked("\x19Ethereum Signed Message:\n32", hash));
    }

    function toEthSignedMessageHash(bytes memory s) internal pure returns (bytes32) {
        return sha256(abi.encodePacked("\x19Ethereum Signed Message:\n", Strings.toString(uint64(s.length)), s));
    }

    function toTypedDataHash(bytes32 domainSeparator, bytes32 structHash) internal pure returns (bytes32) {
        return sha256(abi.encodePacked("\x19\x01", domainSeparator, structHash));
    }
}

abstract contract EIP712 {
    bytes32 private _CACHED_DOMAIN_SEPARATOR;
    uint64 private _CACHED_CHAIN_ID;
    address private _CACHED_THIS;

    bytes32 private _HASHED_NAME;
    bytes32 private _HASHED_VERSION;
    bytes32 private _TYPE_HASH;

    constructor(string memory name, string memory version) {
        bytes32 hashedName = sha256(bytes(name));
        bytes32 hashedVersion = sha256(bytes(version));
        bytes32 typeHash = sha256(
            "EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"
        );
        _HASHED_NAME = hashedName;
        _HASHED_VERSION = hashedVersion;
        _CACHED_CHAIN_ID = 0;
        _CACHED_DOMAIN_SEPARATOR = _buildDomainSeparator(typeHash, hashedName, hashedVersion);
        _CACHED_THIS = tx.accounts.dataAccount.key;
        _TYPE_HASH = typeHash;
    }

    function _domainSeparatorV4() internal view returns (bytes32) {
        if (tx.accounts.dataAccount.key == _CACHED_THIS && uint64(0) == _CACHED_CHAIN_ID) {
            return _CACHED_DOMAIN_SEPARATOR;
        } else {
            return _buildDomainSeparator(_TYPE_HASH, _HASHED_NAME, _HASHED_VERSION);
        }
    }

    function _buildDomainSeparator(
        bytes32 typeHash,
        bytes32 nameHash,
        bytes32 versionHash
    ) private view returns (bytes32) {
        return sha256(abi.encode(typeHash, nameHash, versionHash, uint64(0), tx.accounts.dataAccount.key));
    }

    function _hashTypedDataV4(bytes32 structHash) internal view virtual returns (bytes32) {
        return ECDSA.toTypedDataHash(_domainSeparatorV4(), structHash);
    }
}

@program_id("Wh1te11stChecker111111111111111111111111")
contract whitelistChecker is EIP712 {
    string private constant SIGNING_DOMAIN = "DevvE_LAUNCHPAD";
    string private constant SIGNATURE_VERSION = "1";

    struct Whitelist {
        address userAddress;
        uint64 timestamp;
        uint64 projectId;
        uint64 amount;
        uint64 platformFee;
        bool inETH;
        bytes signature;
    }

    @payer(payer_account)
    @space(512)
    constructor(@mutableSigner payer_account) EIP712(SIGNING_DOMAIN, SIGNATURE_VERSION) {}

    function getSigner(Whitelist memory whitelist) public view returns(address) {
        return _verify(whitelist);
    }

    function _hash(Whitelist memory whitelist) internal view returns (bytes32) {
        return _hashTypedDataV4(sha256(abi.encode(
                sha256("Whitelist(address userAddress,uint256 timestamp,uint256 projectId,uint256 amount,uint256 platformFee,bool inETH)"),
                whitelist.userAddress,
                whitelist.timestamp,
                whitelist.projectId,
                whitelist.amount,
                whitelist.platformFee,
                whitelist.inETH
            )));
    }

    function _verify(Whitelist memory whitelist) internal view returns (address) {
        bytes32 digest = _hash(whitelist);
        return ECDSA.recover(digest, whitelist.signature);
    }
}

abstract contract Context {
    function _msgSender() internal view virtual returns (address) {
        return tx.accounts.dataAccount.key;
    }
    function _msgData() internal view virtual returns (bytes memory) {
        return "";
    }
}

abstract contract ReentrancyGuardUpgradeable is Initializable {
    uint64 private constant _NOT_ENTERED = 1;
    uint64 private constant _ENTERED = 2;
    uint64 private _status;

    function __ReentrancyGuard_init() internal onlyInitializing {
        __ReentrancyGuard_init_unchained();
    }

    function __ReentrancyGuard_init_unchained() internal onlyInitializing {
        _status = _NOT_ENTERED;
    }

    modifier nonReentrant() {
        require(_status != _ENTERED);
        _status = _ENTERED;
        _;
        _status = _NOT_ENTERED;
    }
}

interface IERC20PermitUpgradeable {
    function permit(
        address owner,
        address spender,
        uint64 value,
        uint64 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external;
    function nonces(address owner) external view returns (uint64);
    function DOMAIN_SEPARATOR() external view returns (bytes32);
}

library SafeERC20Upgradeable {
    function safeTransfer(
        address tokenProgram,
        address to,
        uint64 value
    ) internal {
        IERC20Upgradeable(tokenProgram).transfer(to, value);
    }

    function safeTransferFrom(
        address tokenProgram,
        address from,
        address to,
        uint64 value
    ) internal {
        IERC20Upgradeable(tokenProgram).transferFrom(from, to, value);
    }

    function safeApprove(
        address tokenProgram,
        address spender,
        uint64 value
    ) internal {
        require(
            (value == 0) || (IERC20Upgradeable(tokenProgram).allowance(tx.accounts.dataAccount.key, spender) == 0)
        );
        IERC20Upgradeable(tokenProgram).approve(spender, value);
    }

    function safeIncreaseAllowance(
        address tokenProgram,
        address spender,
        uint64 value
    ) internal {
        uint64 newAllowance = IERC20Upgradeable(tokenProgram).allowance(tx.accounts.dataAccount.key, spender) + value;
        IERC20Upgradeable(tokenProgram).approve(spender, newAllowance);
    }

    function safeDecreaseAllowance(
        address tokenProgram,
        address spender,
        uint64 value
    ) internal {
        unchecked {
            uint64 oldAllowance = IERC20Upgradeable(tokenProgram).allowance(tx.accounts.dataAccount.key, spender);
            require(oldAllowance >= value);
            uint64 newAllowance = oldAllowance - value;
            IERC20Upgradeable(tokenProgram).approve(spender, newAllowance);
        }
    }

    function safePermit(
        address tokenProgram,
        address owner,
        address spender,
        uint64 value,
        uint64 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) internal {
        IERC20PermitUpgradeable(tokenProgram).permit(owner, spender, value, deadline, v, r, s);
    }
}

@program_id("DevveTreasury11111111111111111111111111111111")
contract DevveTreasury is OwnableUpgradeable, ReentrancyGuardUpgradeable {
    address public designatedSigner;
    event randomFunction(uint64 randomNumber, uint64 validFrom, uint64 validTo, address _forWhichItIsValid);

    mapping (uint64 => mapping (address => uint64)) public investorInvestedAmountPerProjectInETH;
    mapping (uint64 => mapping (address => uint64)) public investorInvestedAmountPerProjectInUSDT;
    mapping (uint64 => uint64) public projectTotalCollectedInETH;
    mapping (uint64 => uint64) public projectTotalCollectedInUSDT;
    mapping (uint64 => uint64) public projectCollectedInUSDT;
    mapping (uint64 => mapping (bool => bool)) internal onlyOncePerProject;
    mapping (uint64 => mapping (bool => uint64)) public fundsWithdrawn;
    mapping (address => mapping (uint64 => bool)) internal nonceStore;
    mapping (address => mapping (uint64 => bool)) public isRefundedInETH;
    mapping (address => mapping (uint64 => bool)) public isRefundedInUSDT;
    mapping (address => mapping (uint64 => uint64)) internal whichCurreny;
    mapping (uint64 => mapping (uint64 => address[])) public projectUsersInETH;
    mapping (uint64 => mapping (uint64 => address[])) public projectUsersInUSDT;
    mapping (uint64 => uint64) internal projectIdToSlotsInETH;
    mapping (uint64 => uint64) internal projectIdToSlotsInUSDT;
    mapping(address => mapping(uint64 => bool)) public refundAmountInUSDT;
    mapping(address => mapping(uint64 => bool)) public refundAmountInETH;
    mapping(address => bool) public isOwner;
    uint64 public refundAmunt = 0;

    mapping (uint64 => address[]) internal projectUsers;
    mapping(uint64 => mapping(uint64 => bool)) public PlatformFee;

    address public usdt;

    event Deposit(address sender, address receiver, uint64 amount, uint64 projectid);
    event DesignatedSigner(address sender);
    event Owner(address sender);

    @payer(payer_account)
    @space(8192)
    constructor(@mutableSigner payer_account) {
        designatedSigner = tx.accounts.dataAccount.key;
        isOwner[tx.accounts.dataAccount.key] = true;
    }

    function setUSDTAddress(address _usdt) external onlyOwner {
        usdt = _usdt;
    }

    function setDesignatedSigner(address _signer) external onlyOwner {
        require(_signer != address(0));
        designatedSigner = _signer;
        emit DesignatedSigner(_signer);
    }

    modifier onlyOnce(uint64 projectId, bool inETH) {
        require(!onlyOncePerProject[projectId][inETH]);
        _;
    }

    function setOwners(address _address, bool _setStatus) external onlyOwner {
        require(_address != address(0));
        isOwner[_address] = _setStatus;
        emit Owner(_address);
    }

    function getSigner(whitelistChecker.Whitelist memory whitelist) public view returns(address) {
        return _verify(whitelist);
    }

    function _hash(whitelistChecker.Whitelist memory whitelist) internal view returns (bytes32) {
        return sha256(abi.encode(
                sha256("Whitelist(address userAddress,uint256 timestamp,uint256 projectId,uint256 amount,uint256 platformFee,bool inETH)"),
                whitelist.userAddress,
                whitelist.timestamp,
                whitelist.projectId,
                whitelist.amount,
                whitelist.platformFee,
                whitelist.inETH
            ));
    }

    function _verify(whitelistChecker.Whitelist memory whitelist) internal view returns (address) {
        bytes32 digest = _hash(whitelist);
        return ECDSA.recover(digest, whitelist.signature);
    }

    function investInProjects(whitelistChecker.Whitelist memory users) external nonReentrant {
        require(getSigner(users) == designatedSigner);
        require(users.userAddress == tx.accounts.dataAccount.key);
        require(!nonceStore[users.userAddress][users.timestamp]);
        nonceStore[users.userAddress][users.timestamp] = true;
        if (!users.inETH) {
            require(whichCurreny[tx.accounts.dataAccount.key][users.projectId] != 2);
            if (whichCurreny[tx.accounts.dataAccount.key][users.projectId] == 0)
                whichCurreny[tx.accounts.dataAccount.key][users.projectId] = 1;
            uint64 _amountToWithdraw = (users.amount * 10**6 / 100);
            SafeERC20Upgradeable.safeTransferFrom(usdt, tx.accounts.dataAccount.key, tx.accounts.dataAccount.key, _amountToWithdraw);
            investorInvestedAmountPerProjectInUSDT[users.projectId][tx.accounts.dataAccount.key] += _amountToWithdraw;
            projectTotalCollectedInUSDT[users.projectId] += _amountToWithdraw;
            projectCollectedInUSDT[users.projectId] += _amountToWithdraw;
            if (projectUsersInUSDT[users.projectId][projectIdToSlotsInUSDT[users.projectId]].length > 200) {
                projectIdToSlotsInUSDT[users.projectId] += 1;
            }
            projectUsersInUSDT[users.projectId][projectIdToSlotsInUSDT[users.projectId]].push(tx.accounts.dataAccount.key);
            emit Deposit(tx.accounts.dataAccount.key, tx.accounts.dataAccount.key, _amountToWithdraw, users.projectId);
        } else {
            // ETH path removed: msg.value not supported on Solana
        }
        projectUsers[users.projectId].push(tx.accounts.dataAccount.key);
    }

    function withdrawAdminShare(uint64 projectId, bool inETH, whitelistChecker.Whitelist memory users) external onlyOnce(projectId, inETH) {
        require(tx.accounts.dataAccount.key == owner() || isOwner[tx.accounts.dataAccount.key]);
        require(getSigner(users) == designatedSigner);
        require(users.userAddress == tx.accounts.dataAccount.key);
        require(!nonceStore[users.userAddress][users.timestamp]);
        nonceStore[users.userAddress][users.timestamp] = true;
        if (!inETH) {
            uint64 amountToWithdraw = projectCollectedInUSDT[projectId];
            amountToWithdraw = (amountToWithdraw * (users.platformFee)) / 100;
            onlyOncePerProject[projectId][inETH] = true;
            SafeERC20Upgradeable.safeTransfer(usdt, tx.accounts.dataAccount.key, amountToWithdraw);
        } else {
            // ETH path removed: transfer not supported on Solana
        }
    }

    function settleProjectOwnerFunds(whitelistChecker.Whitelist memory users) external nonReentrant {
        require(tx.accounts.dataAccount.key == owner() || isOwner[tx.accounts.dataAccount.key]);
        require(getSigner(users) == designatedSigner);
        require(!nonceStore[users.userAddress][users.timestamp]);
        nonceStore[users.userAddress][users.timestamp] = true;
        uint64 _amountToWithdraw = users.amount;
        if (!users.inETH) {
            fundsWithdrawn[users.projectId][users.inETH] += _amountToWithdraw;
            uint64 deducedAmount = projectCollectedInUSDT[users.projectId] - (projectCollectedInUSDT[users.projectId] * (users.platformFee)) / 100;
            require(deducedAmount >= fundsWithdrawn[users.projectId][users.inETH]);
            projectCollectedInUSDT[users.projectId] -= _amountToWithdraw;
            SafeERC20Upgradeable.safeTransfer(usdt, users.userAddress, _amountToWithdraw);
        } else {
            // ETH path removed: transfer not supported on Solana
        }
    }

    function refund(whitelistChecker.Whitelist memory users) external nonReentrant {
        require(getSigner(users) == designatedSigner);
        require(tx.accounts.dataAccount.key == users.userAddress);
        require(!nonceStore[users.userAddress][users.timestamp]);
        nonceStore[users.userAddress][users.timestamp] = true;
        uint64 amount = (users.amount * 10**6 / 100);
        if (whichCurreny[users.userAddress][users.projectId] == 1) {
            require(!refundAmountInUSDT[users.userAddress][users.projectId]);
            require(investorInvestedAmountPerProjectInUSDT[users.projectId][users.userAddress] >= amount);
            investorInvestedAmountPerProjectInUSDT[users.projectId][users.userAddress] -= amount;
            projectCollectedInUSDT[users.projectId] -= amount;
            refundAmountInUSDT[users.userAddress][users.projectId] = true;
            SafeERC20Upgradeable.safeTransfer(usdt, users.userAddress, amount);
        } else {
            // ETH path removed: transfer not supported on Solana
        }
    }

    function withdrawAllFundsOfAProject(uint64 projectID) external {
        require(tx.accounts.dataAccount.key == owner() || isOwner[tx.accounts.dataAccount.key]);
        uint64 _usdtAmount = projectCollectedInUSDT[projectID];
        uint64 _ethAmount = projectTotalCollectedInETH[projectID];
        require(_usdtAmount > 0 || _ethAmount > 0);
        SafeERC20Upgradeable.safeTransfer(usdt, tx.accounts.dataAccount.key, _usdtAmount);
        projectTotalCollectedInETH[projectID] -= _ethAmount;
        projectCollectedInUSDT[projectID] -= _usdtAmount;
        // ETH transfer removed: not supported on Solana
    }

    function setplatformFee(uint64 projectId, uint64 _platformFee) external view {
        require(tx.accounts.dataAccount.key == owner() || isOwner[tx.accounts.dataAccount.key]);
        PlatformFee[projectId][_platformFee];
        whitelistChecker.Whitelist memory users;
        users.projectId = projectId;
        users.platformFee = _platformFee;
    }

    function refundFromAdminInETH(uint64 projectId, uint64 slotId) external {
        require(tx.accounts.dataAccount.key == owner() || isOwner[tx.accounts.dataAccount.key]);
        uint64 numberOfUsers = uint64(projectUsersInETH[projectId][slotId].length);
        for (uint64 i = 0; i < numberOfUsers; i++) {
            address user = projectUsersInETH[projectId][slotId][i];
            require(!isRefundedInETH[user][projectId]);
            isRefundedInETH[user][projectId] = true;
            projectTotalCollectedInETH[projectId] -= investorInvestedAmountPerProjectInETH[projectId][user];
            investorInvestedAmountPerProjectInETH[projectId][user] -= investorInvestedAmountPerProjectInETH[projectId][user];
            // ETH transfer removed: not supported on Solana
        }
    }

    function refundFromAdminInUSDT(uint64 projectId, uint64 slotId) external {
        require(tx.accounts.dataAccount.key == owner() || isOwner[tx.accounts.dataAccount.key]);
        uint64 numberOfUsers = uint64(projectUsersInUSDT[projectId][slotId].length);
        for (uint64 i = 0; i < numberOfUsers; i++) {
            address user = projectUsersInUSDT[projectId][slotId][i];
            require(!isRefundedInUSDT[user][projectId]);
            isRefundedInUSDT[user][projectId] = true;
            refundAmunt += investorInvestedAmountPerProjectInUSDT[projectId][user];
            projectCollectedInUSDT[projectId] -= investorInvestedAmountPerProjectInUSDT[projectId][user];
            investorInvestedAmountPerProjectInUSDT[projectId][user] -= investorInvestedAmountPerProjectInUSDT[projectId][user];
            SafeERC20Upgradeable.safeTransfer(usdt, user, investorInvestedAmountPerProjectInUSDT[projectId][user]);
        }
    }

    function initialize(address _address) external initializer {
        usdt = _address;
        __Ownable_init();
        __ReentrancyGuard_init();
    }

    function totalInvestorsInProject(uint64 projectId, uint64 slotId) external view returns(uint64, uint64) {
        uint64 inETH = uint64(projectUsersInETH[projectId][slotId].length);
        uint64 inUSDT = uint64(projectUsersInUSDT[projectId][slotId].length);
        return (inETH, inUSDT);
    }
}