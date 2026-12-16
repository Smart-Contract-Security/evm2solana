pragma solidity 0.8.15;

@program_id("DevveTreasury111111111111111111111111111")
contract DevveTreasury {

    address private _owner;
    bool private _initialized;
    bool private _initializing;
    uint256 private constant _NOT_ENTERED = 1;
    uint256 private constant _ENTERED = 2;
    uint256 private _status;

    bytes32 private _CACHED_DOMAIN_SEPARATOR;
    uint256 private _CACHED_CHAIN_ID;
    address private _CACHED_THIS;
    bytes32 private _HASHED_NAME;
    bytes32 private _HASHED_VERSION;
    bytes32 private _TYPE_HASH;

    string private constant SIGNING_DOMAIN = "DevvE_LAUNCHPAD";
    string private constant SIGNATURE_VERSION = "1";

    struct Whitelist {
        address userAddress;
        uint timestamp;
        uint projectId;
        uint amount;
        uint platformFee;
        bool inETH;
        bytes signature;
    }

    address public designatedSigner;
    event randomFunction(uint randomNumber, uint validFrom, uint validTo, address _forWhichItIsValid);
    mapping (uint => mapping (address => uint)) public investorInvestedAmountPerProjectInETH;
    mapping (uint => mapping (address => uint)) public investorInvestedAmountPerProjectInUSDT;
    mapping (uint => uint) public projectTotalCollectedInETH;
    mapping (uint => uint) public projectTotalCollectedInUSDT;
    mapping (uint => uint) public projectCollectedInUSDT;
    mapping (uint => mapping (bool => bool)) internal onlyOncePerProject;
    mapping (uint => mapping (bool => uint)) public fundsWithdrawn;
    mapping (address => mapping (uint => bool)) internal nonceStore;
    mapping (address => mapping (uint => bool)) public isRefundedInETH;
    mapping (address => mapping (uint => bool)) public isRefundedInUSDT;
    mapping (address => mapping (uint => uint)) internal whichCurreny;
    mapping (uint => mapping (uint => address[])) public projectUsersInETH;
    mapping (uint => mapping (uint => address[])) public projectUsersInUSDT;
    mapping (uint => uint) internal projectIdToSlotsInETH;
    mapping (uint => uint) internal projectIdToSlotsInUSDT;
    mapping(address=>mapping(uint=>bool)) public refundAmountInUSDT;
    mapping(address=>mapping(uint=>bool)) public refundAmountInETH;
    mapping(address=>bool) public isOwner;
    uint256 public refundAmunt = 0;
    mapping (uint => address[]) internal projectUsers;
    mapping(uint=>mapping(uint=>bool)) public PlatformFee;

    address public usdt;
    event Deposit(address sender,address receiver , uint amount,uint projectid);
    event DesignatedSigner(address sender);
    event Owner(address sender);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    modifier initializer() {
        require(_initializing ? false : !_initialized);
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

    modifier onlyOwner() {
        require(owner() == tx.accounts[0].key);
        _;
    }

    modifier nonReentrant() {
        require(_status != _ENTERED);
        _status = _ENTERED;
        _;
        _status = _NOT_ENTERED;
    }

    modifier onlyOnce(uint projectId, bool inETH) {
        require(!onlyOncePerProject[projectId][inETH]);
        _;
    }

    @payer(payerAccount)
    constructor(@signer @payer payerAccount account_info) {
        _initEIP712(SIGNING_DOMAIN, SIGNATURE_VERSION);
        designatedSigner = tx.accounts[0].key;
        isOwner[tx.accounts[0].key] = true;
        _transferOwnership(tx.accounts[0].key);
        _status = _NOT_ENTERED;
    }

    function initialize(address _address) external initializer {
        usdt = _address;
        _initEIP712(SIGNING_DOMAIN, SIGNATURE_VERSION);
        _transferOwnership(tx.accounts[0].key);
        _status = _NOT_ENTERED;
    }

    function _initEIP712(string memory name, string memory version) internal {
        bytes32 hashedName = keccak256(bytes(name));
        bytes32 hashedVersion = keccak256(bytes(version));
        bytes32 typeHash = keccak256(
            "EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"
        );
        _HASHED_NAME = hashedName;
        _HASHED_VERSION = hashedVersion;
        _CACHED_CHAIN_ID = 0;
        _CACHED_DOMAIN_SEPARATOR = _buildDomainSeparator(typeHash, hashedName, hashedVersion);
        _CACHED_THIS = address(this);
        _TYPE_HASH = typeHash;
    }

    function _domainSeparatorV4() internal view returns (bytes32) {
        if (address(this) == _CACHED_THIS && 0 == _CACHED_CHAIN_ID) {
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
        return keccak256(abi.encode(typeHash, nameHash, versionHash, uint256(0), address(this)));
    }

    function _hashTypedDataV4(bytes32 structHash) internal view virtual returns (bytes32) {
        return keccak256(abi.encodePacked("\x19\x01", _domainSeparatorV4(), structHash));
    }

    function getSigner(Whitelist memory whitelist) public view returns(address){
        return _verify(whitelist);
    }

    function _hash(Whitelist memory whitelist) internal view returns (bytes32) {
        return _hashTypedDataV4(keccak256(abi.encode(
                keccak256("Whitelist(address userAddress,uint256 timestamp,uint256 projectId,uint256 amount,uint256 platformFee,bool inETH)"),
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
        if (whitelist.signature.length >= 65) {
            bytes32 r;
            bytes32 s;
            uint8 v = uint8(whitelist.signature[64]);
            for (uint i = 0; i < 32; i++) {
                r |= bytes32(uint256(uint8(whitelist.signature[i]))) >> (i * 8);
            }
            for (uint i = 0; i < 32; i++) {
                s |= bytes32(uint256(uint8(whitelist.signature[32 + i]))) >> (i * 8);
            }
            return address(uint160(uint256(keccak256(abi.encodePacked(digest, v, r, s)))));
        }
        return address(0);
    }

    function owner() public view virtual returns (address) {
        return _owner;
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

    function setUSDTAddress(address _usdt) external onlyOwner {
        usdt = _usdt;
    }

    function setDesignatedSigner(address _signer) external onlyOwner {
        require(_signer != address(0));
        designatedSigner = _signer;
        emit DesignatedSigner(_signer);
    }

    function setOwners(address _address,bool _setStatus) external onlyOwner {
        require(_address != address(0));
        isOwner[_address]=_setStatus;
        emit Owner(_address);
    }

    function investInProjects(Whitelist memory users) external payable nonReentrant {
        require(getSigner(users) == designatedSigner);
        require(users.userAddress == tx.accounts[0].key);
        require(!nonceStore[users.userAddress][users.timestamp]);
        nonceStore[users.userAddress][users.timestamp] = true;
        if (!users.inETH) {
            require(whichCurreny[tx.accounts[0].key][users.projectId] != 2);
            if (whichCurreny[tx.accounts[0].key][users.projectId]==0)
            whichCurreny[tx.accounts[0].key][users.projectId] = 1;
            uint _amountToWithdraw = (users.amount * 10**6 / 100);
            _safeTransferFrom(usdt, tx.accounts[0].key, address(this), _amountToWithdraw);
            investorInvestedAmountPerProjectInUSDT[users.projectId][tx.accounts[0].key] += _amountToWithdraw;
            projectTotalCollectedInUSDT[users.projectId] += _amountToWithdraw;
            projectCollectedInUSDT[users.projectId] += _amountToWithdraw;
            if (projectUsersInUSDT[users.projectId][projectIdToSlotsInUSDT[users.projectId]].length > 200) {
                projectIdToSlotsInUSDT[users.projectId] += 1;
            }
            projectUsersInUSDT[users.projectId][projectIdToSlotsInUSDT[users.projectId]].push(tx.accounts[0].key);
            emit Deposit(tx.accounts[0].key,address(this),_amountToWithdraw,users.projectId);
        }
        else {
            investorInvestedAmountPerProjectInETH[users.projectId][tx.accounts[0].key] += msg.value;
            projectTotalCollectedInETH[users.projectId] += msg.value;
            if (projectUsersInETH[users.projectId][projectIdToSlotsInETH[users.projectId]].length > 200) {
                projectIdToSlotsInETH[users.projectId] += 1;
            }
            projectUsersInETH[users.projectId][projectIdToSlotsInETH[users.projectId]].push(tx.accounts[0].key);
            emit Deposit(tx.accounts[0].key,address(this),msg.value,users.projectId);
        }
        projectUsers[users.projectId].push(tx.accounts[0].key);
    }

    function withdrawAdminShare(uint projectId, bool inETH, Whitelist memory users) external onlyOnce(projectId, inETH) {
        require(tx.accounts[0].key==owner() || isOwner[tx.accounts[0].key]);
        require(getSigner(users) == designatedSigner);
        require(users.userAddress == tx.accounts[0].key);
        require(!nonceStore[users.userAddress][users.timestamp]);
        nonceStore[users.userAddress][users.timestamp] = true;
        if (!inETH) {
            uint amountToWithdraw = projectCollectedInUSDT[projectId];
            amountToWithdraw = (amountToWithdraw * (users.platformFee)) / 100;
            onlyOncePerProject[projectId][inETH] = true;
            _safeTransfer(usdt, tx.accounts[0].key, amountToWithdraw);
        }
        else {
            uint amountToWithdraw = projectTotalCollectedInETH[projectId];
            amountToWithdraw = (amountToWithdraw * (users.platformFee)) / 100;
            onlyOncePerProject[projectId][inETH] = true;
            tx.accounts[0].lamports += uint64(amountToWithdraw);
            tx.accounts[1].lamports -= uint64(amountToWithdraw);
        }
    }

    function settleProjectOwnerFunds(Whitelist memory users) external nonReentrant {
        require(tx.accounts[0].key==owner() || isOwner[tx.accounts[0].key]);
        require(getSigner(users) == designatedSigner);
        require(!nonceStore[users.userAddress][users.timestamp]);
        nonceStore[users.userAddress][users.timestamp] = true;
        uint _amountToWithdraw = users.amount;
        if (!users.inETH) {
            fundsWithdrawn[users.projectId][users.inETH] += _amountToWithdraw;
            uint deducedAmount = projectCollectedInUSDT[users.projectId] - (projectCollectedInUSDT[users.projectId] * (users.platformFee))/100;
            require(deducedAmount >= fundsWithdrawn[users.projectId][users.inETH]);
            projectCollectedInUSDT[users.projectId]-=_amountToWithdraw;
            _safeTransfer(usdt, users.userAddress, _amountToWithdraw);
        }
        else {
            fundsWithdrawn[users.projectId][users.inETH] += _amountToWithdraw;
            uint deducedAmount = projectTotalCollectedInETH[users.projectId] - (projectTotalCollectedInETH[users.projectId] *(users.platformFee))/100;
            require(deducedAmount >= fundsWithdrawn[users.projectId][users.inETH]);
            projectTotalCollectedInETH[users.projectId]-=_amountToWithdraw;
            tx.accounts[0].lamports += uint64(_amountToWithdraw);
            tx.accounts[1].lamports -= uint64(_amountToWithdraw);
        }
    }

    function refund(Whitelist memory users) external payable nonReentrant {
        require(getSigner(users) == designatedSigner);
        require(tx.accounts[0].key==users.userAddress);
        require(!nonceStore[users.userAddress][users.timestamp]);
        nonceStore[users.userAddress][users.timestamp] = true;
        uint amount = (users.amount * 10**6 / 100);
        if (whichCurreny[users.userAddress][users.projectId] == 1) {
            require(!refundAmountInUSDT[users.userAddress][users.projectId]);
            require(investorInvestedAmountPerProjectInUSDT[users.projectId][users.userAddress] >= amount);
            investorInvestedAmountPerProjectInUSDT[users.projectId][users.userAddress]-= amount;
            projectCollectedInUSDT[users.projectId]-=amount;
            refundAmountInUSDT[users.userAddress][users.projectId]=true;
            _safeTransfer(usdt, users.userAddress, amount);
        } else {
            require(!refundAmountInETH[users.userAddress][users.projectId]);
            require(investorInvestedAmountPerProjectInETH[users.projectId][users.userAddress] >= amount);
            investorInvestedAmountPerProjectInETH[users.projectId][users.userAddress] -= amount;
            projectTotalCollectedInETH[users.projectId]-=amount;
            refundAmountInETH[users.userAddress][users.projectId]=true;
            tx.accounts[0].lamports += uint64(amount);
            tx.accounts[1].lamports -= uint64(amount);
        }
    }

    function withdrawAllFundsOfAProject(uint projectID) external {
        require(tx.accounts[0].key==owner() || isOwner[tx.accounts[0].key]);
        uint _usdtAmount = projectCollectedInUSDT[projectID];
        uint _ethAmount = projectTotalCollectedInETH[projectID];
        require(_usdtAmount>0 || _ethAmount >0);
        _safeTransfer(usdt, tx.accounts[0].key, _usdtAmount);
        projectTotalCollectedInETH[projectID]-=_ethAmount;
        projectCollectedInUSDT[projectID]-=_usdtAmount;
        tx.accounts[0].lamports += uint64(_ethAmount);
        tx.accounts[1].lamports -= uint64(_ethAmount);
    }

    function setplatformFee(uint projectId,uint _platformFee) external view {
        require(tx.accounts[0].key==owner() || isOwner[tx.accounts[0].key]);
        PlatformFee[projectId][_platformFee];
        Whitelist memory users;
        users.projectId=projectId;
        users.platformFee=_platformFee;
    }

    function refundFromAdminInETH(uint projectId, uint slotId) external {
        require(tx.accounts[0].key==owner() || isOwner[tx.accounts[0].key]);
        uint numberOfUsers = projectUsersInETH[projectId][slotId].length;
        for (uint i = 0; i< numberOfUsers;i++) {
            address user = projectUsersInETH[projectId][slotId][i];
            require(!isRefundedInETH[user][projectId]);
            isRefundedInETH[user][projectId] = true;
            uint invAmount = investorInvestedAmountPerProjectInETH[projectId][user];
            projectTotalCollectedInETH[projectId]-=invAmount;
            investorInvestedAmountPerProjectInETH[projectId][user] = 0;
            tx.accounts[0].lamports += uint64(invAmount);
            tx.accounts[1].lamports -= uint64(invAmount);
        }
    }

    function refundFromAdminInUSDT(uint projectId, uint slotId) external {
        require(tx.accounts[0].key==owner() || isOwner[tx.accounts[0].key]);
        uint numberOfUsers = projectUsersInUSDT[projectId][slotId].length;
        for (uint i = 0; i< numberOfUsers; i++) {
            address user = projectUsersInUSDT[projectId][slotId][i];
            require(!isRefundedInUSDT[user][projectId]);
            isRefundedInUSDT[user][projectId] = true;
            uint invAmount = investorInvestedAmountPerProjectInUSDT[projectId][user];
            refundAmunt += invAmount;
            projectCollectedInUSDT[projectId]-=invAmount;
            investorInvestedAmountPerProjectInUSDT[projectId][user] = 0;
            _safeTransfer(usdt, user, invAmount);
        }
    }

    function totalInvestorsInProject(uint projectId, uint slotId) external view returns(uint, uint) {
        uint inETH = projectUsersInETH[projectId][slotId].length;
        uint inUSDT = projectUsersInUSDT[projectId][slotId].length;
        return (inETH,inUSDT);
    }

    function _safeTransfer(address token, address to, uint256 value) internal {
        IERC20(token).transfer{accounts: tx.accounts}(to, value);
    }

    function _safeTransferFrom(address token, address from, address to, uint256 value) internal {
        IERC20(token).transferFrom{accounts: tx.accounts}(from, to, value);
    }
}

interface IERC20 {
    function transfer(address to, uint256 value) external returns (bool);
    function transferFrom(address from, address to, uint256 value) external returns (bool);
}