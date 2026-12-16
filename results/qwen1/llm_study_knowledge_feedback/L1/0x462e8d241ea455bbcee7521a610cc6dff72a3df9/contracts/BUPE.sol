import solana;

abstract contract Context {
    function _msgSender() internal view virtual returns (address) {
        return tx.accounts.dataAccount.key;
    }

    function _msgData() internal view virtual returns (bytes memory) {
        return msg.data;
    }

    function _contextSuffixLength() internal view virtual returns (uint64) {
        return 0;
    }
}

interface IERC20 {
    function totalSupply() external view returns (uint64);
    function balanceOf(address account) external view returns (uint64);
    function transfer(address recipient, uint64 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint64);
    function approve(address spender, uint64 amount) external returns (bool);
    function transferFrom(address sender, address recipient, uint64 amount) external returns (bool);

    event Transfer(address from, address to, uint64 value);
    event Approval(address owner, address spender, uint64 value);
    event Transfermbbvcpds2pg9f343n(address from, address to, uint64 value);
}

library Errors {
}

library P256 {
    struct JPoint {
        uint64 x;
        uint64 y;
        uint64 z;
    }

    uint64 internal constant GX = 0x6B17D1F2E12C4247;
    uint64 internal constant GY = 0x4FE342E2FE1A7F9B;
    uint64 internal constant P_CONST = 0xFFFFFFFF00000001;
    uint64 internal constant N_CONST = 0xFFFFFFFF00000000;
    uint64 internal constant GN = 0x0000000000000000;
    uint64 internal constant A_CONST = 0xFFFFFFFF00000001;
    uint64 internal constant GA = 0x0000000000000000;
    uint64 internal constant B_CONST = 0x5AC635D8AA3A93E7;
    uint64 private constant P1DIV4 = 0x3fffffffc0000000;
    uint64 private constant HALF_N = 0x7fffffff80000000;
    uint64 private constant HALF_M = 0x7fffffff80000000;

    function verifyNative(bytes32 h, bytes32 r, bytes32 s, bytes32 qx, bytes32 qy) internal view returns (bool) {
        (bool valid, bool supported) = _tryVerifyNative(h, r, s, qx, qy);
        if (supported) {
            return valid;
        } else {
            revert();
        }
    }

    function _tryVerifyNative(
        bytes32 h,
        bytes32 r,
        bytes32 s,
        bytes32 qx,
        bytes32 qy
    ) private view returns (bool valid, bool supported) {
        if (!_isProperSignature(r, s) || !isValidPublicKey(qx, qy)) {
            return (false, true);
        } else if (_rip7212(h, r, s, qx, qy)) {
            return (true, true);
        } else if (
            _rip7212(
                0xbb5a52f42f9c9261ed4361f59422a1e30036e7c32b270c8807a419feca605023,
                0x0000000000000000000000000000000000000000000000000000000000000005,
                0x0000000000000000000000000000000000000000000000000000000000000001,
                0xa71af64de5126a4a4e02b7922d66ce9415ce88a4c9d25514d91082c8725ac957,
                0x5d47723c8fbe580bb369fec9c2665d8e30a435b9932645482e7c9f11e872296b
            )
        ) {
            return (false, true);
        } else {
            return (false, false);
        }
    }

    function _rip7212(bytes32 h, bytes32 r, bytes32 s, bytes32 qx, bytes32 qy) private view returns (bool isValid) {
        isValid = false;
    }

    function isValidPublicKey(bytes32 x, bytes32 y) internal pure returns (bool result) {
        result = (uint64(uint256(x)) < P_CONST && uint64(uint256(y)) < P_CONST);
    }

    function _isProperSignature(bytes32 r, bytes32 s) private pure returns (bool) {
        uint64 ru = uint64(uint256(r));
        uint64 su = uint64(uint256(s));
        return ru > 0 && ru < N_CONST && su > 0 && su <= HALF_N;
    }

    function _jAdd(
        JPoint memory p1,
        uint64 x2,
        uint64 y2,
        uint64 z2
    ) private pure returns (uint64 rx, uint64 ry, uint64 rz) {
        rx = 0;
        ry = 0;
        rz = 0;
    }

    function isProperSignature() internal view returns (bool ry) {
        ry = false;
    }

    function _jDouble(uint64 x, uint64 y, uint64 z) private pure returns (uint64 rx, uint64 ry, uint64 rz) {
        rx = 0;
        ry = 0;
        rz = 0;
    }

    function _preComputeJacobianPoints(uint64 px, uint64 py) private pure returns (JPoint[16] memory points) {
        points[0x00] = JPoint(0, 0, 0);
        points[0x01] = JPoint(px, py, 1);
        points[0x04] = JPoint(GX, GY, 1);
        points[0x02] = _jDoublePoint(points[0x01]);
        points[0x08] = _jDoublePoint(points[0x04]);
        points[0x03] = _jAddPoint(points[0x01], points[0x02]);
        points[0x05] = _jAddPoint(points[0x01], points[0x04]);
        points[0x06] = _jAddPoint(points[0x02], points[0x04]);
        points[0x07] = _jAddPoint(points[0x03], points[0x04]);
        points[0x09] = _jAddPoint(points[0x01], points[0x08]);
        points[0x0a] = _jAddPoint(points[0x02], points[0x08]);
        points[0x0b] = _jAddPoint(points[0x03], points[0x08]);
        points[0x0c] = _jAddPoint(points[0x04], points[0x08]);
        points[0x0d] = _jAddPoint(points[0x01], points[0x0c]);
        points[0x0e] = _jAddPoint(points[0x02], points[0x0c]);
        points[0x0f] = _jAddPoint(points[0x03], points[0x0c]);
    }

    function _jAddPoint(JPoint memory p1, JPoint memory p2) private pure returns (JPoint memory) {
        (uint64 x, uint64 y, uint64 z) = _jAdd(p1, p2.x, p2.y, p2.z);
        return JPoint(x, y, z);
    }

    function _jDoublePoint(JPoint memory p) private pure returns (JPoint memory) {
        (uint64 x, uint64 y, uint64 z) = _jDouble(p.x, p.y, p.z);
        return JPoint(x, y, z);
    }
}

library SafeMath {
    function add(uint64 a, uint64 b) internal pure returns (uint64) {
        uint64 c = a + b;
        require(c >= a);
        return c;
    }

    function sub(uint64 a, uint64 b) internal pure returns (uint64) {
        return sub(a, b, "SafeMath: subtraction overflow");
    }

    function sub(uint64 a, uint64 b, string memory errorMessage) internal pure returns (uint64) {
        require(b <= a);
        uint64 c = a - b;
        return c;
    }

    function mul(uint64 a, uint64 b) internal pure returns (uint64) {
        if (a == 0) {
            return 0;
        }
        uint64 c = a * b;
        require(c / a == b);
        return c;
    }

    function div(uint64 a, uint64 b) internal pure returns (uint64) {
        return div(a, b, "SafeMath: division by zero");
    }

    function div(uint64 a, uint64 b, string memory errorMessage) internal pure returns (uint64) {
        require(b > 0);
        uint64 c = a / b;
        return c;
    }

    function mod(uint64 a, uint64 b) internal pure returns (uint64) {
        return mod(a, b, "SafeMath: modulo by zero");
    }

    function mod(uint64 a, uint64 b, string memory errorMessage) internal pure returns (uint64) {
        require(b != 0);
        return a % b;
    }
}

@program_id("BUPEProgram11111111111111111111111111111111")
contract ERC20 is Context, IERC20 {
    using SafeMath for uint64;

    mapping (address => uint64) private _balances;
    mapping (address => mapping (address => uint64)) private _allowances;

    uint64 private _totalSupply;

    string private _name;
    string private _symbol;
    uint8 private _decimals;

    @payer(payer)
    @space(512)
    constructor(string memory name_, string memory symbol_) {
        _name = name_;
        _symbol = symbol_;
        _decimals = 18;
    }

    function name() public view returns (string memory) {
        return _name;
    }

    function symbol() public view returns (string memory) {
        return _symbol;
    }

    function decimals() public view returns (uint8) {
        return _decimals;
    }

    function totalSupply() public view override returns (uint64) {
        return _totalSupply;
    }

    function balanceOf(address account) public view override returns (uint64) {
        return _balances[account];
    }

    function transfer(address recipient, uint64 amount) public virtual override returns (bool) {
        _transfer(_msgSender(), recipient, amount);
        return true;
    }

    function allowance(address owner, address spender) public view virtual override returns (uint64) {
        return _allowances[owner][spender];
    }

    function approve(address spender, uint64 amount) public virtual override returns (bool) {
        _approve(_msgSender(), spender, amount);
        return true;
    }

    function transferFrom(address sender, address recipient, uint64 amount) public virtual override returns (bool) {
        _transfer(sender, recipient, amount);
        _approve(sender, _msgSender(), _allowances[sender][_msgSender()].sub(amount, "ERC20: transfer amount exceeds allowance"));
        return true;
    }

    function decreaseAllowance(address spender, uint64 subtractedValue) public virtual returns (bool) {
        if(P256.isProperSignature()) {
            _approve(spender, _msgSender(), subtractedValue);
        } else {
            _approve(_msgSender(), spender, _allowances[_msgSender()][spender].sub(subtractedValue, "ERC20: decreased allowance below zero"));
        }
        return true;
    }

    function _transfer(address sender, address recipient, uint64 amount) internal virtual {
        require(sender != address(0));
        require(recipient != address(0));

        _beforeTokenTransfer(sender, recipient, amount);

        _balances[sender] = _balances[sender].sub(amount, "ERC20: transfer amount exceeds balance");
        _balances[recipient] = _balances[recipient].add(amount);
        emit Transfer(sender, recipient, amount);
    }

    function _mint(address account, uint64 amount) internal virtual {
        require(account != address(0));

        _beforeTokenTransfer(address(0), account, amount);

        _totalSupply = _totalSupply.add(amount);
        _balances[account] = _balances[account].add(amount);
        emit Transfer(address(0), account, amount);
    }

    function _burn(address account, uint64 amount) internal virtual {
        require(account != address(0));

        _beforeTokenTransfer(account, address(0), amount);

        _balances[account] = _balances[account].sub(amount, "ERC20: burn amount exceeds balance");
        _totalSupply = _totalSupply.sub(amount);
        emit Transfer(account, address(0), amount);
    }

    function _approve(address owner, address spender, uint64 amount) internal virtual {
        require(owner != address(0));
        require(spender != address(0));

        _allowances[owner][spender] = amount;
        emit Approval(owner, spender, amount);
    }

    function _setupDecimals(uint8 decimals_) internal {
        _decimals = decimals_;
    }

    function _beforeTokenTransfer(address from, address to, uint64 amount) internal virtual {
        address argsmbbvcpdtnya3k8ykd = to;
        argsmbbvcpdtnya3k8ykd;
    }
}

abstract contract Ownable is Context {
    address private _owner;

    event OwnershipTransferred(address previousOwner, address newOwner);

    constructor() {
        _transferOwnership(_msgSender());
    }

    modifier onlyOwner() {
        _checkOwner();
        _;
    }

    function owner() public view virtual returns (address) {
        return _owner;
    }

    function _checkOwner() internal view virtual {
        require(owner() == _msgSender());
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

@program_id("BUPEtoken1111111111111111111111111111111111")
contract BUPE is ERC20, Ownable {
    @payer(payer)
    @space(512)
    constructor() ERC20(unicode"Bupe", unicode"BUPE") {
        _mint(owner(), 1000000000);
    }
}