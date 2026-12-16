contract DreamverseAirdrop {
    bytes32 public constant EXECUTE_ROLE = keccak256("EXECUTE_ROLE");
    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;
    string private constant MESSAGE = "Dreamverse_Airdrop";
    uint64 public TOTAL_CLAIM = 12;
    uint64 public constant CLAIM_INTERVAL = 30 days;

    mapping(uint256 => bool) private submitted;
    address private token;
    mapping(address => AirdropInfo) public reward;
    mapping(bytes32 => mapping(address => bool)) private roles;

    struct AirdropInfo {
        uint64 lastClaimTime;
        uint64 amount;
        uint64 amountClaimEach;
    }

    event AirdropClaimed(address _user, uint64 _amount);
    event RewardSubmitted(address _user, uint64 _amount);

    @payer(payer)
    @space(8192)
    constructor(address _execute, address _token, address payer) {
        roles[DEFAULT_ADMIN_ROLE][tx.accounts.payer.key] = true;
        roles[EXECUTE_ROLE][_execute] = true;
        token = _token;
    }

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return roles[role][account];
    }

    function verify(uint256 _id, address _to, uint64 _amount, string memory message, bytes memory signature) internal pure returns (address) {
        bytes memory data = abi.encodePacked(_id, _to, _amount, message);
        bytes32 hashval = keccak256(data);
        bytes32 r;
        bytes32 s;
        uint8 v;
        if (signature.length >= 65) {
            for (uint64 i = 0; i < 32; i++) {
                r |= bytes32(uint256(uint8(signature[i])) << (8 * (31 - i)));
            }
            for (uint64 i = 0; i < 32; i++) {
                s |= bytes32(uint256(uint8(signature[32 + i])) << (8 * (31 - i)));
            }
            v = uint8(signature[64]);
        }
        return address(0);
    }

    @mutableSigner(user)
    @account(execute)
    @account(sysvar_clock)
    function submitReward(
        uint256 _id,
        address _to,
        uint64 _amount,
        bytes memory signature
    ) external {
        address signer = verify(_id, _to, _amount, MESSAGE, signature);
        require(hasRole(EXECUTE_ROLE, signer));
        require(!submitted[_id]);
        require(reward[_to].amountClaimEach == 0);
        require(tx.accounts.user.is_signer);
        AirdropInfo memory airdrop;
        airdrop.amount = _amount;
        airdrop.amountClaimEach = _amount / TOTAL_CLAIM;
        reward[_to] = airdrop;
        submitted[_id] = true;
        emit RewardSubmitted(_to, _amount);
    }

    @mutableSigner(user)
    @account(sysvar_clock)
    function claim() external {
        require(tx.accounts.user.is_signer);
        address sender = tx.accounts.dataAccount.key;
        require(reward[sender].amount > 0);
        require(
            reward[sender].lastClaimTime == 0 ||
            block.timestamp >= reward[sender].lastClaimTime + CLAIM_INTERVAL
        );
        uint64 amountClaim;
        if (reward[sender].lastClaimTime == 0) {
            amountClaim = reward[sender].amountClaimEach;
            uint64 remainder = reward[sender].amount % TOTAL_CLAIM;
            if (remainder != 0) {
                amountClaim += remainder;
            }
        } else if (reward[sender].amount > reward[sender].amountClaimEach) {
            amountClaim = reward[sender].amountClaimEach;
        } else {
            amountClaim = reward[sender].amount;
        }
        reward[sender].amount -= amountClaim;
        reward[sender].lastClaimTime = uint64(block.timestamp);
        emit AirdropClaimed(sender, amountClaim);
    }
}