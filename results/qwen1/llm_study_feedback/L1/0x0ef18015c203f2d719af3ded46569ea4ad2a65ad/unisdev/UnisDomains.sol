// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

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

    uint256 public fee3   = 0.30 ether;
    uint256 public fee4   = 0.10 ether;
    uint256 public fee5   = 0.03 ether;
    uint256 public feeGen = 0.005 ether;

    event Registered(bytes32 indexed nh, string name, address indexed owner, address indexed target, uint64 expiresAt);
    event Renewed(bytes32 indexed nh, uint64 newExpiresAt);
    event Transferred(bytes32 indexed nh, address indexed from, address indexed to);
    event TargetSet(bytes32 indexed nh, address indexed target);
    event TextSet(bytes32 indexed nh, string key, string value);
    event PrimaryNameSet(address indexed who, bytes32 indexed nh);
    event FeesSet(uint256 fee3, uint256 fee4, uint256 fee5, uint256 feeGen);
    event TreasurySet(address indexed prev, address indexed next);
    event AdminPassed(address indexed prev, address indexed next);

    modifier onlyAdmin() { if (tx.accounts[0].key != admin) revert("NotAdmin"); _; }
    modifier onlyOwner(bytes32 nh) {
        Record memory r = records[nh];
        if (r.owner != tx.accounts[0].key || block.timestamp >= r.expiresAt) revert("NotOwner");
        _;
    }

    @payer(payer)
    constructor(address _admin, address _treasury, account_info payer) {
        if (_admin == address(0) || _treasury == address(0)) revert("ZeroAddress");
        admin    = _admin;
        treasury = _treasury;
    }

    function namehash(string memory name) public pure returns (bytes32) {
        return keccak256(abi.encodePacked(name, ".uni"));
    }

    function _validate(string memory name) internal pure {
        bytes memory b = bytes(name);
        uint256 len = b.length;
        if (len < 3 || len > 32) revert("BadName");
        for (uint256 i; i < len; ) {
            bytes1 c = b[i];
            bool ok =
                (c >= 0x30 && c <= 0x39) ||
                (c >= 0x61 && c <= 0x7a) ||
                (c == 0x2d && i != 0 && i != len - 1);
            if (!ok) revert("BadName");
            unchecked { i++; }
        }
    }

    function feeFor(string memory name) public view returns (uint256) {
        uint256 len = bytes(name).length;
        if (len == 3) return fee3;
        if (len == 4) return fee4;
        if (len == 5) return fee5;
        return feeGen;
    }

    function isAvailable(bytes32 nh) public view returns (bool) {
        Record memory r = records[nh];
        return r.owner == address(0) || block.timestamp >= r.expiresAt;
    }

    @payer(payer)
    function register(string calldata name, address target, account_info payer) external returns (bytes32 nh) {
        _validate(name);
        nh = namehash(name);
        Record memory r = records[nh];
        if (r.owner != address(0) && block.timestamp < r.expiresAt) revert("AlreadyRegistered");

        address signer = tx.accounts[0].key;
        uint64 nowTs = uint64(block.timestamp);
        records[nh] = Record({
            owner:        signer,
            target:       target == address(0) ? signer : target,
            registeredAt: nowTs,
            expiresAt:    nowTs + ONE_YEAR
        });

        emit Registered(nh, name, signer, records[nh].target, records[nh].expiresAt);
    }

    function renew(string calldata name) external {
        bytes32 nh = namehash(name);
        Record storage r = records[nh];
        if (r.owner == address(0)) revert("NotOwner");

        uint64 base = uint64(block.timestamp) > r.expiresAt
            ? uint64(block.timestamp)
            : r.expiresAt;
        r.expiresAt = base + ONE_YEAR;

        emit Renewed(nh, r.expiresAt);
    }

    function transferDomain(bytes32 nh, address to) external onlyOwner(nh) {
        if (to == address(0)) revert("ZeroAddress");
        address from = records[nh].owner;
        records[nh].owner = to;
        if (primaryName[from] == nh) primaryName[from] = bytes32(0);
        emit Transferred(nh, from, to);
    }

    function setTarget(bytes32 nh, address target) external onlyOwner(nh) {
        records[nh].target = target;
        emit TargetSet(nh, target);
    }

    @payer(payer)
    function setText(bytes32 nh, string calldata key, string calldata value, account_info payer) external onlyOwner(nh) {
        textRecords[nh][key] = value;
        emit TextSet(nh, key, value);
    }

    function setPrimary(bytes32 nh) external onlyOwner(nh) {
        address signer = tx.accounts[0].key;
        primaryName[signer] = nh;
        emit PrimaryNameSet(signer, nh);
    }

    function clearPrimary() external {
        address signer = tx.accounts[0].key;
        emit PrimaryNameSet(signer, bytes32(0));
        primaryName[signer] = bytes32(0);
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

    function setFees(uint256 _fee3, uint256 _fee4, uint256 _fee5, uint256 _feeGen) external onlyAdmin {
        fee3   = _fee3;
        fee4   = _fee4;
        fee5   = _fee5;
        feeGen = _feeGen;
        emit FeesSet(_fee3, _fee4, _fee5, _feeGen);
    }

    function setTreasury(address t) external onlyAdmin {
        if (t == address(0)) revert("ZeroAddress");
        emit TreasurySet(treasury, t);
        treasury = t;
    }

    function passAdmin(address next) external onlyAdmin {
        if (next == address(0)) revert("ZeroAddress");
        emit AdminPassed(admin, next);
        admin = next;
    }
}