import 'solana';

@program_id("UnisDomains11111111111111111111111111111111")
contract UnisDomains {
    uint64 public constant ONE_YEAR = 365 days;

    address public admin;
    address public treasury;

    struct Record {
        address owner;
        address target;
        uint64  registeredAt;
        uint64  expiresAt;
    }

    mapping(bytes32 => Record) public records;
    mapping(bytes32 => mapping(string => string)) public textRecords;
    mapping(address => bytes32) public primaryName;

    uint64 public fee3   = 300000000000000000;
    uint64 public fee4   = 100000000000000000;
    uint64 public fee5   = 30000000000000000;
    uint64 public feeGen = 5000000000000000;

    event Registered(bytes32 nh, string name, address owner, address target, uint64 expiresAt);
    event Renewed(bytes32 nh, uint64 newExpiresAt);
    event Transferred(bytes32 nh, address from, address to);
    event TargetSet(bytes32 nh, address target);
    event TextSet(bytes32 nh, string key, string value);
    event PrimaryNameSet(address who, bytes32 nh);
    event FeesSet(uint64 fee3, uint64 fee4, uint64 fee5, uint64 feeGen);
    event TreasurySet(address prev, address next);
    event AdminPassed(address prev, address next);

    @payer(payer)
    @space(8192)
    constructor(address _admin, address _treasury) {
        require(_admin != address(0));
        require(_treasury != address(0));
        admin    = _admin;
        treasury = _treasury;
    }

    function namehash(string memory name) public pure returns (bytes32) {
        return sha256(abi.encodePacked(name, ".uni"));
    }

    function _validate(string memory name) internal pure {
        bytes memory b = bytes(name);
        uint64 len = uint64(b.length);
        require(len >= 3 && len <= 32);
        for (uint64 i = 0; i < len; i++) {
            bytes1 c = b[i];
            bool ok =
                (c >= 0x30 && c <= 0x39) ||
                (c >= 0x61 && c <= 0x7a) ||
                (c == 0x2d && i != 0 && i != len - 1);
            require(ok);
        }
    }

    function feeFor(string memory name) public view returns (uint64) {
        uint64 len = uint64(bytes(name).length);
        if (len == 3) return fee3;
        if (len == 4) return fee4;
        if (len == 5) return fee5;
        return feeGen;
    }

    function isAvailable(bytes32 nh) public view returns (bool) {
        Record memory r = records[nh];
        return r.owner == address(0) || block.timestamp >= r.expiresAt;
    }

    function register(string calldata name, address target) external returns (bytes32 nh) {
        _validate(name);
        nh = namehash(name);
        Record memory r = records[nh];
        require(r.owner == address(0) || block.timestamp >= r.expiresAt);

        uint64 nowTs = uint64(block.timestamp);
        address caller = tx.accounts.dataAccount.key;
        address resolvedTarget = target == address(0) ? caller : target;
        records[nh] = Record({
            owner:        caller,
            target:       resolvedTarget,
            registeredAt: nowTs,
            expiresAt:    nowTs + ONE_YEAR
        });

        emit Registered(nh, name, caller, resolvedTarget, nowTs + ONE_YEAR);
    }

    function renew(string calldata name) external {
        bytes32 nh = namehash(name);
        Record storage r = records[nh];
        require(r.owner != address(0));

        uint64 base = uint64(block.timestamp) > r.expiresAt
            ? uint64(block.timestamp)
            : r.expiresAt;
        r.expiresAt = base + ONE_YEAR;

        emit Renewed(nh, r.expiresAt);
    }

    function transferDomain(bytes32 nh, address to) external {
        require(to != address(0));
        Record storage r = records[nh];
        address caller = tx.accounts.dataAccount.key;
        require(r.owner == caller && block.timestamp < r.expiresAt);
        address from = r.owner;
        r.owner = to;
        if (primaryName[from] == nh) primaryName[from] = bytes32(0);
        emit Transferred(nh, from, to);
    }

    function setTarget(bytes32 nh, address target) external {
        Record storage r = records[nh];
        address caller = tx.accounts.dataAccount.key;
        require(r.owner == caller && block.timestamp < r.expiresAt);
        r.target = target;
        emit TargetSet(nh, target);
    }

    function setText(bytes32 nh, string calldata key, string calldata value) external {
        Record storage r = records[nh];
        address caller = tx.accounts.dataAccount.key;
        require(r.owner == caller && block.timestamp < r.expiresAt);
        textRecords[nh][key] = value;
        emit TextSet(nh, key, value);
    }

    function setPrimary(bytes32 nh) external {
        Record storage r = records[nh];
        address caller = tx.accounts.dataAccount.key;
        require(r.owner == caller && block.timestamp < r.expiresAt);
        primaryName[caller] = nh;
        emit PrimaryNameSet(caller, nh);
    }

    function clearPrimary() external {
        address caller = tx.accounts.dataAccount.key;
        emit PrimaryNameSet(caller, bytes32(0));
        primaryName[caller] = bytes32(0);
    }

    function resolve(string calldata name) external view returns (address) {
        bytes32 nh = namehash(name);
        Record memory r = records[nh];
        if (r.owner == address(0) || block.timestamp >= r.expiresAt) return address(0);
        return r.target;
    }

    function ownerOf(string calldata name) external view returns (address) {
        Record memory r = records[namehash(name)];
        if (r.owner == address(0) || block.timestamp >= r.expiresAt) return address(0);
        return r.owner;
    }

    function lookupPrimary(address who) external view returns (bytes32) {
        bytes32 nh = primaryName[who];
        if (nh == bytes32(0)) return bytes32(0);
        Record memory r = records[nh];
        if (r.owner != who || block.timestamp >= r.expiresAt) return bytes32(0);
        return nh;
    }

    function setFees(uint64 _fee3, uint64 _fee4, uint64 _fee5, uint64 _feeGen) external {
        address caller = tx.accounts.dataAccount.key;
        require(caller == admin);
        fee3   = _fee3;
        fee4   = _fee4;
        fee5   = _fee5;
        feeGen = _feeGen;
        emit FeesSet(_fee3, _fee4, _fee5, _feeGen);
    }

    function setTreasury(address t) external {
        address caller = tx.accounts.dataAccount.key;
        require(caller == admin);
        require(t != address(0));
        emit TreasurySet(treasury, t);
        treasury = t;
    }

    function passAdmin(address next) external {
        address caller = tx.accounts.dataAccount.key;
        require(caller == admin);
        require(next != address(0));
        emit AdminPassed(admin, next);
        admin = next;
    }
}