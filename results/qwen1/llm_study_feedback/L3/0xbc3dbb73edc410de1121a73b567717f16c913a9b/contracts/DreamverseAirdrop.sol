@program_id("DreamverseAirdrop111111111111111111111111111")
contract DreamverseAirdrop {
    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;
    bytes32 public constant EXECUTE_ROLE = keccak256("EXECUTE_ROLE");
    string private constant MESSAGE = "Dreamverse_Airdrop";
    uint256 public TOTAL_CLAIM = 12;
    uint256 public constant CLAIM_INTERVAL = 30 days;

    mapping(address => mapping(bytes32 => bool)) private _roles;
    mapping(uint256 => bool) private submitted;
    address private token;
    mapping(address => AirdropInfo) public reward;

    struct AirdropInfo {
        uint256 lastClaimTime;
        uint256 amount;
        uint256 amountClaimEach;
    }

    event AirdropClaimed(address indexed _user, uint256 _amount);
    event RewardSubmitted(address indexed _user, uint256 _amount);
    event RoleGranted(bytes32 indexed role, address indexed account, address indexed sender);

    constructor(address _execute, address _token) {
        _setupRole(DEFAULT_ADMIN_ROLE, tx.accounts[0].key);
        _setupRole(EXECUTE_ROLE, _execute);
        token = _token;
    }

    function _setupRole(bytes32 role, address account) internal {
        _roles[account][role] = true;
        emit RoleGranted(role, account, tx.accounts[0].key);
    }

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return _roles[account][role];
    }

    function verify(uint256 _id, address _to, uint256 _amount, string memory _message, bytes memory signature) internal pure returns (address) {
        bytes32 messageHash = keccak256(abi.encodePacked(_id, _to, _amount, _message));
        bytes32 ethSignedMessageHash = keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", messageHash));
        return recoverSigner(ethSignedMessageHash, signature);
    }

    function recoverSigner(bytes32 hash, bytes memory sig) internal pure returns (address) {
        require(sig.length == 65, "Invalid signature length");
        bytes32 r;
        bytes32 s;
        uint8 v;
        for (uint256 i = 0; i < 32; i++) {
            r[i] = sig[i];
        }
        for (uint256 i = 0; i < 32; i++) {
            s[i] = sig[32 + i];
        }
        v = uint8(sig[64]);
        if (v < 27) {
            v += 27;
        }
        require(v == 27 || v == 28, "Invalid signature v value");
        return address(keccak256(abi.encodePacked(hash, v, r, s)));
    }

    function submitReward(
        uint256 _id,
        address _to,
        uint256 _amount,
        bytes memory signature
    ) external {
        address signer = verify(_id, _to, _amount, MESSAGE, signature);
        require(hasRole(EXECUTE_ROLE, signer), "Signer does not have EXECUTE_ROLE");
        require(!submitted[_id], "Request already submitted");
        require(reward[_to].amountClaimEach == 0, "User already register airdrop");
        require(tx.accounts[0].key == _to, "Sender must be equal to recipient");
        AirdropInfo storage airdrop = reward[_to];
        airdrop.amount = _amount;
        airdrop.amountClaimEach = _amount / TOTAL_CLAIM;
        submitted[_id] = true;
        emit RewardSubmitted(_to, _amount);
    }

    function claim() external {
        address sender = tx.accounts[0].key;
        require(reward[sender].amount > 0, "Reward not existed");
        require(
            reward[sender].lastClaimTime == 0 ||
            block.timestamp >= reward[sender].lastClaimTime + CLAIM_INTERVAL,
            "Claim interval not passed"
        );
        uint256 amountClaim;
        if (reward[sender].lastClaimTime == 0) {
            amountClaim = reward[sender].amountClaimEach;
            uint256 remainder = reward[sender].amount % TOTAL_CLAIM;
            if (remainder != 0) {
                amountClaim += remainder;
            }
        } else if (reward[sender].amount > reward[sender].amountClaimEach) {
            amountClaim = reward[sender].amountClaimEach;
        } else {
            amountClaim = reward[sender].amount;
        }

        (bool success, bytes memory data) = token.call(
            abi.encodeWithSignature("balanceOf(address)", address(this))
        );
        require(success, "Balance check failed");
        uint256 bal = abi.decode(data, (uint256));
        require(bal >= amountClaim, "Insufficient amount");

        (bool transferSuccess, ) = token.call(
            abi.encodeWithSignature("transfer(address,uint256)", sender, amountClaim)
        );
        require(transferSuccess, "Transfer failed");

        reward[sender].amount -= amountClaim;
        reward[sender].lastClaimTime = block.timestamp;
        emit AirdropClaimed(sender, amountClaim);
    }
}