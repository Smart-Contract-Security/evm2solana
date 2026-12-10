@program_id("DreamverseAirdrop111111111111111111111111111")
contract DreamverseAirdrop {
    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;
    bytes32 public constant EXECUTE_ROLE = keccak256("EXECUTE_ROLE");
    string private constant MESSAGE = "Dreamverse_Airdrop";
    uint256 public TOTAL_CLAIM = 12;
    uint256 public constant CLAIM_INTERVAL = 30 days;

    mapping(bytes32 => mapping(address => bool)) private _roles;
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

    @payer(payer)
    constructor(address payer, address _execute, address _token) {
        _setupRole(DEFAULT_ADMIN_ROLE, tx.accounts[payer].key);
        _setupRole(EXECUTE_ROLE, _execute);
        token = _token;
    }

    function _setupRole(bytes32 role, address account) internal {
        _roles[role][account] = true;
        emit RoleGranted(role, account, msg.sender);
    }

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return _roles[role][account];
    }

    function verify(
        uint256 _id,
        address _to,
        uint256 _amount,
        string memory _message,
        bytes memory signature
    ) internal pure returns (address) {
        bytes memory prefixBytes = bytes("\x19Ethereum Signed Message:\n");
        bytes memory messageBytes = abi.encodePacked(_id, _to, _amount, _message);
        uint256 messageLength = messageBytes.length;
        bytes memory lengthStr = bytes(toAsciiString(messageLength));
        bytes memory fullMessage = abi.encodePacked(prefixBytes, lengthStr, messageBytes);
        bytes32 hash = keccak256(fullMessage);
        return recoverSigner(hash, signature);
    }

    function toAsciiString(uint256 x) internal pure returns (string memory) {
        if (x == 0) return "0";
        uint256 temp = x;
        uint256 digits;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(digits);
        while (x != 0) {
            digits -= 1;
            buffer[digits] = bytes1(uint8(48 + uint256(x % 10)));
            x /= 10;
        }
        return string(buffer);
    }

    function recoverSigner(bytes32 hash, bytes memory sig) internal pure returns (address) {
        require(sig.length == 65, "Invalid signature length");
        bytes32 r;
        bytes32 s;
        uint8 v;
        assembly {
            r := mload(add(sig, 32))
            s := mload(add(sig, 64))
            v := byte(0, mload(add(sig, 96)))
        }
        if (v < 27) v += 27;
        require(v == 27 || v == 28, "Invalid signature v value");
        return ecrecover(hash, v, r, s);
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
        require(msg.sender == _to, "Sender must be equal to recipient");
        AirdropInfo memory airdrop;
        airdrop.amount = _amount;
        airdrop.amountClaimEach = _amount / TOTAL_CLAIM;
        reward[_to] = airdrop;
        submitted[_id] = true;
        emit RewardSubmitted(_to, _amount);
    }

    function claim() external {
        require(reward[msg.sender].amount > 0, "Reward not existed");
        require(
            reward[msg.sender].lastClaimTime == 0 ||
            block.timestamp >= reward[msg.sender].lastClaimTime + CLAIM_INTERVAL,
            "Claim interval not passed"
        );
        uint256 amountClaim;
        if (reward[msg.sender].lastClaimTime == 0) {
            amountClaim = reward[msg.sender].amountClaimEach;
            uint256 remainder = reward[msg.sender].amount % TOTAL_CLAIM;
            if (remainder != 0) {
                amountClaim += remainder;
            }
        } else if (reward[msg.sender].amount > reward[msg.sender].amountClaimEach) {
            amountClaim = reward[msg.sender].amountClaimEach;
        } else {
            amountClaim = reward[msg.sender].amount;
        }
        (bool successBal, bytes memory retBal) = token.call(abi.encodeWithSignature("balanceOf(address)", address(this)));
        require(successBal, "Balance call failed");
        uint256 bal = abi.decode(retBal, (uint256));
        require(bal >= amountClaim, "Insufficient amount");
        (bool successTransfer,) = token.call(abi.encodeWithSignature("transfer(address,uint256)", msg.sender, amountClaim));
        require(successTransfer, "Transfer failed");
        reward[msg.sender].amount = reward[msg.sender].amount - amountClaim;
        reward[msg.sender].lastClaimTime = block.timestamp;
        emit AirdropClaimed(msg.sender, amountClaim);
    }
}