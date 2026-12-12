import 'solana';

library ECDSA {
    enum RecoverError {
        NoError,
        InvalidSignature,
        InvalidSignatureLength,
        InvalidSignatureS
    }

    function tryRecover(bytes32 hash, bytes memory signature) internal pure returns (address, RecoverError, bytes32) {
        if (signature.length == 65) {
            return (address(0), RecoverError.NoError, bytes32(0));
        } else {
            uint64 sigLen = uint64(signature.length);
            bytes32 lenBytes;
            for (uint64 i = 0; i < 8; i++) {
                lenBytes[24 + i] = bytes1(uint8(sigLen >> (i * 8)));
            }
            return (address(0), RecoverError.InvalidSignatureLength, lenBytes);
        }
    }

    function recover(bytes32 hash, bytes memory signature) internal pure returns (address) {
        (address recovered, RecoverError err, bytes32 errorArg) = tryRecover(hash, signature);
        _throwError(err, errorArg);
        return recovered;
    }

    function tryRecover(bytes32 hash, bytes32 r, bytes32 vs) internal pure returns (address, RecoverError, bytes32) {
        bytes32 s = vs & bytes32(0x7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff);
        uint64 vsUint = 0;
        for (uint64 i = 0; i < 8; i++) {
            vsUint |= uint64(uint8(vs[i])) << (i * 8);
        }
        uint8 v = uint8((vsUint >> 63) + 27);
        return tryRecover(hash, v, r, s);
    }

    function recover(bytes32 hash, bytes32 r, bytes32 vs) internal pure returns (address) {
        (address recovered, RecoverError err, bytes32 errorArg) = tryRecover(hash, r, vs);
        _throwError(err, errorArg);
        return recovered;
    }

    function tryRecover(
        bytes32 hash,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) internal pure returns (address, RecoverError, bytes32) {
        uint64 sUint = 0;
        for (uint64 i = 0; i < 8; i++) {
            sUint |= uint64(uint8(s[i])) << (i * 8);
        }
        if (sUint > 0x7FFFFFFFFFFFFFFF) {
            return (address(0), RecoverError.InvalidSignatureS, s);
        }
        return (address(0), RecoverError.NoError, bytes32(0));
    }

    function recover(bytes32 hash, uint8 v, bytes32 r, bytes32 s) internal pure returns (address) {
        (address recovered, RecoverError err, bytes32 errorArg) = tryRecover(hash, v, r, s);
        _throwError(err, errorArg);
        return recovered;
    }

    function _throwError(RecoverError err, bytes32 errorArg) private pure {
        if (err == RecoverError.NoError) {
            return;
        }
        revert("ECDSA error");
    }
}

abstract contract ReentrancyGuard {
    uint64 private constant NOT_ENTERED = 1;
    uint64 private constant ENTERED = 2;
    uint64 private _status;

    constructor() {
        _status = NOT_ENTERED;
    }

    modifier nonReentrant() {
        _nonReentrantBefore();
        _;
        _nonReentrantAfter();
    }

    function _nonReentrantBefore() private {
        if (_status == ENTERED) {
            revert("ReentrancyGuard: reentrant call");
        }
        _status = ENTERED;
    }

    function _nonReentrantAfter() private {
        _status = NOT_ENTERED;
    }

    function _reentrancyGuardEntered() internal view returns (bool) {
        return _status == ENTERED;
    }
}

library Address {
    function sendValue(address recipient, uint64 amount) internal {
        revert("sendValue not supported on Solana");
    }

    function functionCall(address target, bytes memory data) internal returns (bytes memory) {
        revert("functionCall not supported on Solana");
    }

    function functionCallWithValue(address target, bytes memory data, uint64 value) internal returns (bytes memory) {
        revert("functionCallWithValue not supported on Solana");
    }

    function functionStaticCall(address target, bytes memory data) internal view returns (bytes memory) {
        revert("functionStaticCall not supported on Solana");
    }

    function verifyCallResultFromTarget(
        address target,
        bool success,
        bytes memory returndata
    ) internal view returns (bytes memory) {
        if (!success) {
            revert("Address: low-level call failed");
        }
        return returndata;
    }

    function verifyCallResult(bool success, bytes memory returndata) internal pure returns (bytes memory) {
        if (!success) {
            revert("Address: low-level call failed");
        }
        return returndata;
    }
}

interface IERC20Permit {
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

interface IERC20 {
    event Transfer(address from, address to, uint64 value);
    event Approval(address owner, address spender, uint64 value);

    function totalSupply() external view returns (uint64);
    function balanceOf(address account) external view returns (uint64);
    function transfer(address to, uint64 value) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint64);
    function approve(address spender, uint64 value) external returns (bool);
    function transferFrom(address from, address to, uint64 value) external returns (bool);
}

library SafeERC20 {
    function safeTransfer(IERC20 token, address to, uint64 value) internal {
        require(token.transfer(to, value), "SafeERC20: transfer failed");
    }

    function safeTransferFrom(IERC20 token, address from, address to, uint64 value) internal {
        require(token.transferFrom(from, to, value), "SafeERC20: transferFrom failed");
    }

    function safeIncreaseAllowance(IERC20 token, address spender, uint64 value) internal {
        uint64 oldAllowance = token.allowance(tx.accounts.dataAccount.key, spender);
        require(token.approve(spender, oldAllowance + value), "SafeERC20: approve failed");
    }

    function safeDecreaseAllowance(IERC20 token, address spender, uint64 requestedDecrease) internal {
        uint64 currentAllowance = token.allowance(tx.accounts.dataAccount.key, spender);
        require(currentAllowance >= requestedDecrease, "SafeERC20: decreased allowance below zero");
        require(token.approve(spender, currentAllowance - requestedDecrease), "SafeERC20: approve failed");
    }

    function forceApprove(IERC20 token, address spender, uint64 value) internal {
        require(token.approve(spender, value), "SafeERC20: approve failed");
    }
}

interface IERC20Errors {
}

interface IERC721Errors {
}

interface IERC1155Errors {
}

library SignedMath {
    function max(int64 a, int64 b) internal pure returns (int64) {
        return a > b ? a : b;
    }

    function min(int64 a, int64 b) internal pure returns (int64) {
        return a < b ? a : b;
    }

    function average(int64 a, int64 b) internal pure returns (int64) {
        int64 x = (a & b) + ((a ^ b) >> 1);
        return x + (int64(uint64(x) >> 63) & (a ^ b));
    }

    function abs(int64 n) internal pure returns (uint64) {
        return uint64(n >= 0 ? n : -n);
    }
}

library Math {
    enum Rounding {
        Floor,
        Ceil,
        Trunc,
        Expand
    }

    function tryAdd(uint64 a, uint64 b) internal pure returns (bool, uint64) {
        uint64 c = a + b;
        if (c < a) return (false, 0);
        return (true, c);
    }

    function trySub(uint64 a, uint64 b) internal pure returns (bool, uint64) {
        if (b > a) return (false, 0);
        return (true, a - b);
    }

    function tryMul(uint64 a, uint64 b) internal pure returns (bool, uint64) {
        if (a == 0) return (true, 0);
        uint64 c = a * b;
        if (c / a != b) return (false, 0);
        return (true, c);
    }

    function tryDiv(uint64 a, uint64 b) internal pure returns (bool, uint64) {
        if (b == 0) return (false, 0);
        return (true, a / b);
    }

    function tryMod(uint64 a, uint64 b) internal pure returns (bool, uint64) {
        if (b == 0) return (false, 0);
        return (true, a % b);
    }

    function max(uint64 a, uint64 b) internal pure returns (uint64) {
        return a > b ? a : b;
    }

    function min(uint64 a, uint64 b) internal pure returns (uint64) {
        return a < b ? a : b;
    }

    function average(uint64 a, uint64 b) internal pure returns (uint64) {
        return (a & b) + (a ^ b) / 2;
    }

    function ceilDiv(uint64 a, uint64 b) internal pure returns (uint64) {
        if (b == 0) {
            return a / b;
        }
        return a == 0 ? 0 : (a - 1) / b + 1;
    }

    function mulDiv(uint64 x, uint64 y, uint64 denominator) internal pure returns (uint64 result) {
        if (denominator == 0) revert("Math: division by zero");
        uint64 prod0 = x * y;
        result = prod0 / denominator;
        return result;
    }

    function mulDiv(uint64 x, uint64 y, uint64 denominator, Rounding rounding) internal pure returns (uint64) {
        uint64 result = mulDiv(x, y, denominator);
        if (unsignedRoundsUp(rounding) && (x * y) % denominator > 0) {
            result += 1;
        }
        return result;
    }

    function sqrt(uint64 a) internal pure returns (uint64) {
        if (a == 0) {
            return 0;
        }
        uint64 result = 1 << (log2(a) >> 1);
        result = (result + a / result) >> 1;
        result = (result + a / result) >> 1;
        result = (result + a / result) >> 1;
        result = (result + a / result) >> 1;
        result = (result + a / result) >> 1;
        result = (result + a / result) >> 1;
        result = (result + a / result) >> 1;
        return min(result, a / result);
    }

    function sqrt(uint64 a, Rounding rounding) internal pure returns (uint64) {
        uint64 result = sqrt(a);
        return result + (unsignedRoundsUp(rounding) && result * result < a ? 1 : 0);
    }

    function log2(uint64 value) internal pure returns (uint64) {
        uint64 result = 0;
        if (value >> 32 > 0) {
            value >>= 32;
            result += 32;
        }
        if (value >> 16 > 0) {
            value >>= 16;
            result += 16;
        }
        if (value >> 8 > 0) {
            value >>= 8;
            result += 8;
        }
        if (value >> 4 > 0) {
            value >>= 4;
            result += 4;
        }
        if (value >> 2 > 0) {
            value >>= 2;
            result += 2;
        }
        if (value >> 1 > 0) {
            result += 1;
        }
        return result;
    }

    function log2(uint64 value, Rounding rounding) internal pure returns (uint64) {
        uint64 result = log2(value);
        return result + (unsignedRoundsUp(rounding) && (uint64(1) << result) < value ? 1 : 0);
    }

    function log10(uint64 value) internal pure returns (uint64) {
        uint64 result = 0;
        if (value >= 10000000000000000) {
            value /= 10000000000000000;
            result += 16;
        }
        if (value >= 100000000) {
            value /= 100000000;
            result += 8;
        }
        if (value >= 10000) {
            value /= 10000;
            result += 4;
        }
        if (value >= 100) {
            value /= 100;
            result += 2;
        }
        if (value >= 10) {
            result += 1;
        }
        return result;
    }

    function log10(uint64 value, Rounding rounding) internal pure returns (uint64) {
        uint64 result = log10(value);
        uint64 p = 1;
        for (uint64 i = 0; i < result; i++) p *= 10;
        return result + (unsignedRoundsUp(rounding) && p < value ? 1 : 0);
    }

    function log256(uint64 value) internal pure returns (uint64) {
        uint64 result = 0;
        if (value >> 32 > 0) {
            value >>= 32;
            result += 4;
        }
        if (value >> 16 > 0) {
            value >>= 16;
            result += 2;
        }
        if (value >> 8 > 0) {
            result += 1;
        }
        return result;
    }

    function log256(uint64 value, Rounding rounding) internal pure returns (uint64) {
        uint64 result = log256(value);
        return result + (unsignedRoundsUp(rounding) && (uint64(1) << (result << 3)) < value ? 1 : 0);
    }

    function unsignedRoundsUp(Rounding rounding) internal pure returns (bool) {
        return uint8(rounding) % 2 == 1;
    }
}

library Strings {
    bytes16 private constant HEX_DIGITS = "0123456789abcdef";
    uint8 private constant ADDRESS_LENGTH = 32;

    function toString(uint64 value) internal pure returns (string memory) {
        if (value == 0) return "0";
        uint64 temp = value;
        uint64 digits;
        while (temp != 0) {
            temp /= 10;
            digits++;
        }
        bytes memory buffer = new bytes(digits);
        while (value != 0) {
            digits -= 1;
            buffer[digits] = bytes1(uint8(48 + uint8(value % 10)));
            value /= 10;
        }
        return string(buffer);
    }

    function toStringSigned(int64 value) internal pure returns (string memory) {
        return string.concat(value < 0 ? "-" : "", toString(SignedMath.abs(value)));
    }

    function toHexString(uint64 value) internal pure returns (string memory) {
        return toHexString(value, Math.log256(value) + 1);
    }

    function toHexString(uint64 value, uint64 length) internal pure returns (string memory) {
        uint64 localValue = value;
        bytes memory buffer = new bytes(2 * length + 2);
        buffer[0] = "0";
        buffer[1] = "x";
        for (uint64 i = 2 * length + 1; i > 1; --i) {
            buffer[i] = HEX_DIGITS[localValue & 0xf];
            localValue >>= 4;
        }
        require(localValue == 0, "Strings: hex length insufficient");
        return string(buffer);
    }

    function toHexString(address addr) internal pure returns (string memory) {
        return toHexString(0, ADDRESS_LENGTH);
    }

    function equal(string memory a, string memory b) internal pure returns (bool) {
        return keccak256(bytes(a)) == keccak256(bytes(b));
    }
}

library MessageHashUtils {
    function toEthSignedMessageHash(bytes32 messageHash) internal pure returns (bytes32 digest) {
        digest = keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", messageHash));
    }

    function toEthSignedMessageHash(bytes memory message) internal pure returns (bytes32) {
        return keccak256(bytes.concat("\x19Ethereum Signed Message:\n", bytes(Strings.toString(uint64(message.length))), message));
    }

    function toDataWithIntendedValidatorHash(address validator, bytes memory data) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked(hex"19_00", validator, data));
    }

    function toTypedDataHash(bytes32 domainSeparator, bytes32 structHash) internal pure returns (bytes32 digest) {
        digest = keccak256(abi.encodePacked(hex"19_01", domainSeparator, structHash));
    }
}

abstract contract Context {
    function _msgSender() internal view virtual returns (address) {
        return tx.accounts.dataAccount.key;
    }

    function _msgData() internal view virtual returns (bytes calldata) {
        revert("_msgData not available on Solana");
    }

    function _contextSuffixLength() internal view virtual returns (uint64) {
        return 0;
    }
}

abstract contract Ownable is Context {
    address private _owner;

    event OwnershipTransferred(address previousOwner, address newOwner);

    constructor(address initialOwner) {
        if (initialOwner == address(0)) {
            revert("Ownable: invalid owner");
        }
        _transferOwnership(initialOwner);
    }

    modifier onlyOwner() {
        _checkOwner();
        _;
    }

    function owner() public view virtual returns (address) {
        return _owner;
    }

    function _checkOwner() internal view virtual {
        if (owner() != _msgSender()) {
            revert("Ownable: unauthorized");
        }
    }

    function renounceOwnership() public virtual onlyOwner {
        _transferOwnership(address(0));
    }

    function transferOwnership(address newOwner) public virtual onlyOwner {
        if (newOwner == address(0)) {
            revert("Ownable: invalid owner");
        }
        _transferOwnership(newOwner);
    }

    function _transferOwnership(address newOwner) internal virtual {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }
}

interface IERC721Receiver {
    function onERC721Received(
        address operator,
        address from,
        uint64 tokenId,
        bytes calldata data
    ) external returns (bytes4);
}

interface IERC165 {
    function supportsInterface(bytes4 interfaceId) external view returns (bool);
}

abstract contract ERC165 is IERC165 {
    function supportsInterface(bytes4 interfaceId) public view virtual override returns (bool) {
        return interfaceId == type(IERC165).interfaceId;
    }
}

interface IERC721 is IERC165 {
    event Transfer(address from, address to, uint64 tokenId);
    event Approval(address owner, address approved, uint64 tokenId);
    event ApprovalForAll(address owner, address operator, bool approved);

    function balanceOf(address owner) external view returns (uint64 balance);
    function ownerOf(uint64 tokenId) external view returns (address owner);
    function safeTransferFrom(address from, address to, uint64 tokenId, bytes calldata data) external;
    function safeTransferFrom(address from, address to, uint64 tokenId) external;
    function transferFrom(address from, address to, uint64 tokenId) external;
    function approve(address to, uint64 tokenId) external;
    function setApprovalForAll(address operator, bool approved) external;
    function getApproved(uint64 tokenId) external view returns (address operator);
    function isApprovedForAll(address owner, address operator) external view returns (bool);
}

interface IERC4906 is IERC165, IERC721 {
    event MetadataUpdate(uint64 _tokenId);
    event BatchMetadataUpdate(uint64 _fromTokenId, uint64 _toTokenId);
}

interface IERC721Enumerable is IERC721 {
    function totalSupply() external view returns (uint64);
    function tokenOfOwnerByIndex(address owner, uint64 index) external view returns (uint64);
    function tokenByIndex(uint64 index) external view returns (uint64);
}

interface IERC721Metadata is IERC721 {
    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function tokenURI(uint64 tokenId) external view returns (string memory);
}

abstract contract ERC721 is Context, ERC165, IERC721, IERC721Metadata {
    using Strings for uint64;

    string private _name;
    string private _symbol;

    mapping(uint64 => address) private _owners;
    mapping(address => uint64) private _balances;
    mapping(uint64 => address) private _tokenApprovals;
    mapping(address => mapping(address => bool)) private _operatorApprovals;

    constructor(string memory name_, string memory symbol_) {
        _name = name_;
        _symbol = symbol_;
    }

    function supportsInterface(bytes4 interfaceId) public view virtual override(ERC165, IERC165) returns (bool) {
        return
            interfaceId == type(IERC721).interfaceId ||
            interfaceId == type(IERC721Metadata).interfaceId ||
            super.supportsInterface(interfaceId);
    }

    function balanceOf(address owner) public view virtual returns (uint64) {
        if (owner == address(0)) {
            revert("ERC721: invalid owner");
        }
        return _balances[owner];
    }

    function ownerOf(uint64 tokenId) public view virtual returns (address) {
        return _requireOwned(tokenId);
    }

    function name() public view virtual returns (string memory) {
        return _name;
    }

    function symbol() public view virtual returns (string memory) {
        return _symbol;
    }

    function tokenURI(uint64 tokenId) public view virtual override returns (string memory) {
        _requireOwned(tokenId);
        string memory baseURI = _baseURI();
        return bytes(baseURI).length > 0 ? string.concat(baseURI, tokenId.toString()) : "";
    }

    function _baseURI() internal view virtual returns (string memory) {
        return "";
    }

    function approve(address to, uint64 tokenId) public virtual {
        _approve(to, tokenId, _msgSender());
    }

    function getApproved(uint64 tokenId) public view virtual returns (address) {
        _requireOwned(tokenId);
        return _getApproved(tokenId);
    }

    function setApprovalForAll(address operator, bool approved) public virtual {
        _setApprovalForAll(_msgSender(), operator, approved);
    }

    function isApprovedForAll(address owner, address operator) public view virtual returns (bool) {
        return _operatorApprovals[owner][operator];
    }

    function transferFrom(address from, address to, uint64 tokenId) public virtual {
        if (to == address(0)) {
            revert("ERC721: invalid receiver");
        }
        address previousOwner = _update(to, tokenId, _msgSender());
        if (previousOwner != from) {
            revert("ERC721: incorrect owner");
        }
    }

    function safeTransferFrom(address from, address to, uint64 tokenId) public {
        safeTransferFrom(from, to, tokenId, "");
    }

    function safeTransferFrom(address from, address to, uint64 tokenId, bytes memory data) public virtual {
        transferFrom(from, to, tokenId);
        _checkOnERC721Received(from, to, tokenId, data);
    }

    function _ownerOf(uint64 tokenId) internal view virtual returns (address) {
        return _owners[tokenId];
    }

    function _getApproved(uint64 tokenId) internal view virtual returns (address) {
        return _tokenApprovals[tokenId];
    }

    function _isAuthorized(address owner, address spender, uint64 tokenId) internal view virtual returns (bool) {
        return
            spender != address(0) &&
            (owner == spender || isApprovedForAll(owner, spender) || _getApproved(tokenId) == spender);
    }

    function _checkAuthorized(address owner, address spender, uint64 tokenId) internal view virtual {
        if (!_isAuthorized(owner, spender, tokenId)) {
            if (owner == address(0)) {
                revert("ERC721: nonexistent token");
            } else {
                revert("ERC721: insufficient approval");
            }
        }
    }

    function _increaseBalance(address account, uint64 value) internal virtual {
        _balances[account] += value;
    }

    function _update(address to, uint64 tokenId, address auth) internal virtual returns (address) {
        address from = _ownerOf(tokenId);

        if (auth != address(0)) {
            _checkAuthorized(from, auth, tokenId);
        }

        if (from != address(0)) {
            _approve(address(0), tokenId, address(0), false);
            _balances[from] -= 1;
        }

        if (to != address(0)) {
            _balances[to] += 1;
        }

        _owners[tokenId] = to;

        emit Transfer(from, to, tokenId);

        return from;
    }

    function _mint(address to, uint64 tokenId) internal {
        if (to == address(0)) {
            revert("ERC721: invalid receiver");
        }
        address previousOwner = _update(to, tokenId, address(0));
        if (previousOwner != address(0)) {
            revert("ERC721: invalid sender");
        }
    }

    function _safeMint(address to, uint64 tokenId) internal {
        _safeMint(to, tokenId, "");
    }

    function _safeMint(address to, uint64 tokenId, bytes memory data) internal virtual {
        _mint(to, tokenId);
        _checkOnERC721Received(address(0), to, tokenId, data);
    }

    function _burn(uint64 tokenId) internal {
        address previousOwner = _update(address(0), tokenId, address(0));
        if (previousOwner == address(0)) {
            revert("ERC721: nonexistent token");
        }
    }

    function _transfer(address from, address to, uint64 tokenId) internal {
        if (to == address(0)) {
            revert("ERC721: invalid receiver");
        }
        address previousOwner = _update(to, tokenId, address(0));
        if (previousOwner == address(0)) {
            revert("ERC721: nonexistent token");
        } else if (previousOwner != from) {
            revert("ERC721: incorrect owner");
        }
    }

    function _safeTransfer(address from, address to, uint64 tokenId) internal {
        _safeTransfer(from, to, tokenId, "");
    }

    function _safeTransfer(address from, address to, uint64 tokenId, bytes memory data) internal virtual {
        _transfer(from, to, tokenId);
        _checkOnERC721Received(from, to, tokenId, data);
    }

    function _approve(address to, uint64 tokenId, address auth) internal {
        _approve(to, tokenId, auth, true);
    }

    function _approve(address to, uint64 tokenId, address auth, bool emitEvent) internal virtual {
        if (emitEvent || auth != address(0)) {
            address owner = _requireOwned(tokenId);
            if (auth != address(0) && owner != auth && !isApprovedForAll(owner, auth)) {
                revert("ERC721: invalid approver");
            }
            if (emitEvent) {
                emit Approval(owner, to, tokenId);
            }
        }
        _tokenApprovals[tokenId] = to;
    }

    function _setApprovalForAll(address owner, address operator, bool approved) internal virtual {
        if (operator == address(0)) {
            revert("ERC721: invalid operator");
        }
        _operatorApprovals[owner][operator] = approved;
        emit ApprovalForAll(owner, operator, approved);
    }

    function _requireOwned(uint64 tokenId) internal view returns (address) {
        address owner = _ownerOf(tokenId);
        if (owner == address(0)) {
            revert("ERC721: nonexistent token");
        }
        return owner;
    }

    function _checkOnERC721Received(address from, address to, uint64 tokenId, bytes memory data) private {
    }
}

abstract contract ERC721URIStorage is IERC4906, ERC721 {
    using Strings for uint64;

    bytes4 private constant ERC4906_INTERFACE_ID = 0x49064906;

    mapping(uint64 => string) private _tokenURIs;

    function supportsInterface(bytes4 interfaceId) public view virtual override(ERC165, ERC721, IERC165) returns (bool) {
        return interfaceId == ERC4906_INTERFACE_ID || super.supportsInterface(interfaceId);
    }

    function tokenURI(uint64 tokenId) public view virtual override returns (string memory) {
        _requireOwned(tokenId);

        string memory _tokenURI = _tokenURIs[tokenId];
        string memory base = _baseURI();

        if (bytes(base).length == 0) {
            return _tokenURI;
        }
        if (bytes(_tokenURI).length > 0) {
            return string.concat(base, _tokenURI);
        }

        return super.tokenURI(tokenId);
    }

    function _setTokenURI(uint64 tokenId, string memory _tokenURI) internal virtual {
        _tokenURIs[tokenId] = _tokenURI;
        emit MetadataUpdate(tokenId);
    }
}

abstract contract ERC721Enumerable is ERC721, IERC721Enumerable {
    mapping(address => mapping(uint64 => uint64)) private _ownedTokens;
    mapping(uint64 => uint64) private _ownedTokensIndex;

    uint64[] private _allTokens;
    mapping(uint64 => uint64) private _allTokensIndex;

    function supportsInterface(bytes4 interfaceId) public view virtual override(ERC165, IERC165, ERC721) returns (bool) {
        return interfaceId == type(IERC721Enumerable).interfaceId || super.supportsInterface(interfaceId);
    }

    function tokenOfOwnerByIndex(address owner, uint64 index) public view virtual returns (uint64) {
        if (index >= balanceOf(owner)) {
            revert("ERC721Enumerable: owner index out of bounds");
        }
        return _ownedTokens[owner][index];
    }

    function totalSupply() public view virtual returns (uint64) {
        return uint64(_allTokens.length);
    }

    function tokenByIndex(uint64 index) public view virtual returns (uint64) {
        if (index >= totalSupply()) {
            revert("ERC721Enumerable: global index out of bounds");
        }
        return _allTokens[index];
    }

    function _update(address to, uint64 tokenId, address auth) internal virtual override returns (address) {
        address previousOwner = super._update(to, tokenId, auth);

        if (previousOwner == address(0)) {
            _addTokenToAllTokensEnumeration(tokenId);
        } else if (previousOwner != to) {
            _removeTokenFromOwnerEnumeration(previousOwner, tokenId);
        }
        if (to == address(0)) {
            _removeTokenFromAllTokensEnumeration(tokenId);
        } else if (previousOwner != to) {
            _addTokenToOwnerEnumeration(to, tokenId);
        }

        return previousOwner;
    }

    function _addTokenToOwnerEnumeration(address to, uint64 tokenId) private {
        uint64 length = balanceOf(to) - 1;
        _ownedTokens[to][length] = tokenId;
        _ownedTokensIndex[tokenId] = length;
    }

    function _addTokenToAllTokensEnumeration(uint64 tokenId) private {
        _allTokensIndex[tokenId] = uint64(_allTokens.length);
        _allTokens.push(tokenId);
    }

    function _removeTokenFromOwnerEnumeration(address from, uint64 tokenId) private {
        uint64 lastTokenIndex = balanceOf(from);
        uint64 tokenIndex = _ownedTokensIndex[tokenId];

        if (tokenIndex != lastTokenIndex) {
            uint64 lastTokenId = _ownedTokens[from][lastTokenIndex];
            _ownedTokens[from][tokenIndex] = lastTokenId;
            _ownedTokensIndex[lastTokenId] = tokenIndex;
        }

        delete _ownedTokensIndex[tokenId];
        delete _ownedTokens[from][lastTokenIndex];
    }

    function _removeTokenFromAllTokensEnumeration(uint64 tokenId) private {
        uint64 lastTokenIndex = uint64(_allTokens.length) - 1;
        uint64 tokenIndex = _allTokensIndex[tokenId];

        uint64 lastTokenId = _allTokens[lastTokenIndex];

        _allTokens[tokenIndex] = lastTokenId;
        _allTokensIndex[lastTokenId] = tokenIndex;

        delete _allTokensIndex[tokenId];
        _allTokens.pop();
    }

    function _increaseBalance(address account, uint64 amount) internal virtual override {
        if (amount > 0) {
            revert("ERC721Enumerable: batch mint not allowed");
        }
        super._increaseBalance(account, amount);
    }
}

@program_id("MetaCrafTVNodeProgram1D11111111111111111111")
contract MetaCraftVNode is ERC721, IERC721Receiver, ReentrancyGuard {
    using ECDSA for bytes32;
    address public erc20TokenAddr;
    uint64 public tokenDecimals;
    uint64 public _tokenIds;
    address private _owner;

    mapping(address => bool) public _mintedAddresses;
    string public constant nodeTokenURI = "ipfs://QmZ1n7S2UHFmBbiGFzFHYsTJoLwbU29rTDquxPccSNqajg";
    uint64 public mintPrice;
    bool public locked = true;
    bool public halted = false;

    mapping(address => address) public parent;
    mapping(uint64 => address) public tokenOwner;
    mapping(address => NodeInfo) public nodes;

    uint64 constant public PRICE_INCREMENT = 1;
    uint64 constant public ID_INCREMENT = 5;
    uint64 constant public MAX_ID = 50000;

    address public publicKey = address("Ee8b45a0c599e8E6512297f99687BF5FE3359147000000000000");
    address public feeAddress = address("498d09597e35f00ECaB97f5A10F6369aDde00364000000000000");

    event NodeStatusChange(address owner, address parent, uint64 tokenId, string status, uint64 timestamp);
    event TransactionSigned(address by, uint64 transactionId);

    event NodeEvents(
        uint64 timeStamp,
        address eventSender,
        string eventName
    );

    struct TokenInfo {
        uint64 tokenId;
        address tokenOwner;
        uint64 tokenPrice;
        uint64 mintTimestamp;
    }
    struct NodeInfo {
        address nodeAddress;
        address nodeParent;
        uint64 stakeYears;
        TokenInfo tokenInfo;
    }
    enum TransactionType {
        AddOwner,
        RemoveOwner,
        SetParameter,
        SetSalesAddress
    }
    struct SetTransaction {
        TransactionType txType;
        bytes data;
        uint8 signatureCount;
        uint64 timestamp;
        uint64 readyForExecutionTimestamp;
        bool executed;
    }

    mapping(uint64 => SetTransaction) private _settransactions;
    uint64[] private _pendingTransactions;
    mapping(uint64 => mapping(address => bool)) private signatures;

    modifier notExecuted(uint64 transactionId) {
        SetTransaction memory transaction = _settransactions[transactionId];
        require(transaction.timestamp > 0, "transaction not exist!");
        require(!_settransactions[transactionId].executed, "Transaction already executed");
        _;
    }

    mapping(address => uint8) private _validOwners;
    uint64 public constant observationPeriod = 86400;
    uint64 public constant maxPendingTime = 345600;

    uint64 constant MIN_SIGNATURES = 3;
    address[] public validOwners;
    uint64 private _transactionIdx;

    @payer(payer)
    @space(65536)
    constructor(
        string memory _name,
        string memory _symbol,
        address _erc20TokenAddr,
        uint64 _decimals
    ) ERC721(_name, _symbol) {
        tokenDecimals = _decimals;
        _owner = tx.accounts.payer.key;
        erc20TokenAddr = _erc20TokenAddr;

        _validOwners[address("486d3D3e599985B00547783E447c2d799d7d2eE5000000000000")] = 1;
        _validOwners[address("498d09597e35f00ECaB97f5A10F6369aDde00364000000000000")] = 1;
        _validOwners[address("a1813Fb2A6882E8248CD4d4C789480F50CAf7ca4000000000000")] = 1;

        validOwners.push(address("486d3D3e599985B00547783E447c2d799d7d2eE5000000000000"));
        validOwners.push(address("498d09597e35f00ECaB97f5A10F6369aDde00364000000000000"));
        validOwners.push(address("498d09597e35f00ECaB97f5A10F6369aDde00364000000000000"));
    }

    function onERC721Received(address, address, uint64, bytes calldata)
    external
    override
    pure
    returns(bytes4)
    {
        return 0x150b7a02;
    }

    modifier onlySelf() {
        require(tx.accounts.dataAccount.key == address(this), "Unauthorized: can only be called by the contract itself");
        _;
    }

    modifier validOwner() {
        require(_validOwners[tx.accounts.dataAccount.key] == 1, "not Authorized Mulsig User !");
        _;
    }

    function addOwner(address newOwner) public {
        require(tx.accounts.dataAccount.key == _owner, "Only owner can set Parameters");
        require(_validOwners[newOwner] != 1, "This Owner Already a Valid Owner!");
        require(newOwner != address(0), "Zero Address Error!");

        TransactionType txType = TransactionType.AddOwner;
        bytes memory data = abi.encodeWithSelector(this.setOwner.selector, newOwner, uint8(1));
        addSetTransaction(txType, data);

        emit NodeEvents(block.timestamp, tx.accounts.dataAccount.key, "AddValieOwner");
    }

    function removeOwner(address remOwner) public {
        require(tx.accounts.dataAccount.key == _owner, "Only owner can set Parameters");
        require(_validOwners[remOwner] == 1, "This Owner Not a Valid Owner!");
        require(remOwner != address(0), "Zero Address Error!");

        TransactionType txType = TransactionType.RemoveOwner;
        bytes memory data = abi.encodeWithSelector(this.setOwner.selector, remOwner, uint8(0));
        addSetTransaction(txType, data);

        emit NodeEvents(block.timestamp, tx.accounts.dataAccount.key, "RemoveValieOwner");
    }

    function setParameters(bool isLock_, bool isHalt_) public {
        require(tx.accounts.dataAccount.key == _owner, "Only owner can set Parameters");

        TransactionType txType = TransactionType.SetParameter;
        bytes memory data = abi.encodeWithSelector(this.setLockHalt.selector, isLock_, isHalt_);
        addSetTransaction(txType, data);

        emit NodeEvents(block.timestamp, tx.accounts.dataAccount.key, "setParamters");
    }

    function setSalesAddress(address _feeAddress) public {
        require(tx.accounts.dataAccount.key == _owner, "Only owner can set Parameters");

        TransactionType txType = TransactionType.SetSalesAddress;
        bytes memory data = abi.encodeWithSelector(this.setFeeAddress.selector, _feeAddress);
        addSetTransaction(txType, data);

        emit NodeEvents(block.timestamp, tx.accounts.dataAccount.key, "setSalesAddress");
    }

    function isValidFunctionSelector(TransactionType _type, bytes4 selector) private view returns (bool) {
        if (_type == TransactionType.AddOwner && selector == this.setOwner.selector) return true;
        if (_type == TransactionType.RemoveOwner && selector == this.setOwner.selector) return true;
        if (_type == TransactionType.SetParameter && selector == this.setLockHalt.selector) return true;
        if (_type == TransactionType.SetSalesAddress && selector == this.setFeeAddress.selector) return true;
        return false;
    }

    function deleteMaxPendingTx() private {
        require(_pendingTransactions.length <= 1, "has pending txs! Please sign them first");

        if (_pendingTransactions.length == 1) {
            uint64 txId = _pendingTransactions[0];

            SetTransaction storage pendingsetTx = _settransactions[txId];

            if (pendingsetTx.timestamp > 0) {
                if (block.timestamp - pendingsetTx.timestamp > maxPendingTime) {
                    deleteSetTx(txId);
                } else {
                    revert("has pending txs yet! Please sign them first");
                }
            }
        }
    }

    function setOwner(address setOwnerAddr, uint8 _status) public onlySelf {
        _validOwners[setOwnerAddr] = _status;

        if (_status == 0) {
            uint64 ownerLength = uint64(validOwners.length);
            for (uint64 i = 0; i < ownerLength; i++) {
                if (validOwners[i] == setOwnerAddr) {
                    validOwners[i] = validOwners[ownerLength - 1];
                    validOwners.pop();
                    break;
                }
            }
        } else if (_status == 1) {
            validOwners.push(setOwnerAddr);
        }
    }

    function setLockHalt(bool isLock_, bool isHalt_) public onlySelf {
        locked = isLock_;
        halted = isHalt_;
    }

    function setFeeAddress(address _feeAddress) public onlySelf {
        feeAddress = _feeAddress;
    }

    function addSetTransaction(TransactionType _type, bytes memory _data) private {
        require(tx.accounts.dataAccount.key == _owner, "Only owner can set Parameters");
        require(_data.length >= 4, "Data too short for a valid function selector");
        bytes4 sel = bytes4(uint32(uint8(_data[0])) | (uint32(uint8(_data[1])) << 8) | (uint32(uint8(_data[2])) << 16) | (uint32(uint8(_data[3])) << 24));
        require(isValidFunctionSelector(_type, sel), "Invalid function selector for transaction type");

        deleteMaxPendingTx();

        uint64 transactionId = _transactionIdx++;

        _settransactions[transactionId] = SetTransaction({
            txType: _type,
            data: _data,
            signatureCount: 0,
            timestamp: block.timestamp,
            readyForExecutionTimestamp: block.timestamp,
            executed: false
        });
        _pendingTransactions.push(transactionId);
    }

    function signSetTransaction(uint64 transactionId) public validOwner notExecuted(transactionId) {
        SetTransaction memory transaction = _settransactions[transactionId];
        require(transaction.timestamp > 0, "transaction not exist!");
        require(!transaction.executed, "Transaction already executed");

        require(!signatures[transactionId][tx.accounts.dataAccount.key], "Signature already provided");

        if (transaction.txType == TransactionType.SetSalesAddress) {
            require(block.timestamp - transaction.timestamp >= 86400, "Time Lockin for 24 Hours for each signers !");
        }

        signatures[transactionId][tx.accounts.dataAccount.key] = true;
        _settransactions[transactionId].signatureCount++;
        _settransactions[transactionId].timestamp = block.timestamp;
        uint64 ownerCount = uint64(validOwners.length);
        uint64 signCount = ownerCount >= 3 ? MIN_SIGNATURES : ownerCount;
        if (_settransactions[transactionId].signatureCount == signCount) {
            if (transaction.txType == TransactionType.SetSalesAddress) {
                _settransactions[transactionId].readyForExecutionTimestamp = block.timestamp + observationPeriod;
            } else {
                _settransactions[transactionId].readyForExecutionTimestamp = block.timestamp;
                executeSetTransaction(transactionId);
            }
        }
        emit TransactionSigned(tx.accounts.dataAccount.key, transactionId);
    }

    function executeSetTransaction(uint64 transactionId) public validOwner {
        SetTransaction storage transaction = _settransactions[transactionId];
        require(transaction.signatureCount >= MIN_SIGNATURES, "Signs Not Satisfied");
        require(transaction.readyForExecutionTimestamp > 0, "Transaction is not ready for execution");
        require(block.timestamp >= transaction.readyForExecutionTimestamp, "Transaction is not ready for execution");

        revert("executeSetTransaction: self-call not supported on Solana");
    }

    function deleteSetTx(uint64 transactionId) private {
        SetTransaction memory transaction = _settransactions[transactionId];
        require(transaction.timestamp > 0, "transaction not exist!");

        uint64 txLength = uint64(_pendingTransactions.length);
        for (uint64 i = 0; i < txLength; i++) {
            if (_pendingTransactions[i] == transactionId) {
                _pendingTransactions[i] = _pendingTransactions[txLength - 1];
                _pendingTransactions.pop();
                break;
            }
        }
        delete _settransactions[transactionId];
    }

    function getPendingTransactions() view public returns (uint64[] memory) {
        return _pendingTransactions;
    }

    function getPendingTransaction(uint64 transactionId) view public returns (SetTransaction memory) {
        SetTransaction memory pendingsetTx = _settransactions[transactionId];
        return pendingsetTx;
    }

    function getValidOwner(address checkOwner) view public returns (uint8, address[] memory) {
        return (_validOwners[checkOwner], validOwners);
    }

    function tokenURI(uint64 tokenId) public view virtual override returns (string memory) {
        require(tokenId <= _tokenIds, "ERC721Metadata: URI query for nonexistent token");
        return nodeTokenURI;
    }

    function buyNode(
        uint64 timestamp,
        bytes32 nonce,
        bytes calldata signature,
        address parentAddress,
        uint64 maxPrice,
        uint64 stakeYear
    )
    nonReentrant
    external
    returns (uint64) {
        require(!halted, "Node Halted!");

        address caller = tx.accounts.dataAccount.key;

        bytes32 challenge = getChallenge(timestamp, nonce, parentAddress, caller);
        bool isVerified = verified(publicKey, challenge, signature);
        require(isVerified, "Verify Error!");
        require(!_mintedAddresses[caller], "Address already minted an NFT");
        if (parentAddress != address(0)) {
            require(_mintedAddresses[parentAddress], "parent Not Minted Already");
            if (parent[caller] == address(0)) parent[caller] = parentAddress;
            else require(parent[caller] == parentAddress, "parentAddress Error!");
        } else if (parentAddress == address(0)) {
            parent[caller] = address(0);
        }

        uint64 newItemId = ++_tokenIds;

        mintPrice = calculatePrice(newItemId);
        require(mintPrice <= maxPrice, "price overflow");

        _mint(address(this), newItemId);

        tokenOwner[newItemId] = caller;

        _mintedAddresses[caller] = true;

        TokenInfo memory token = TokenInfo({
            tokenId: newItemId,
            tokenOwner: caller,
            tokenPrice: mintPrice,
            mintTimestamp: block.timestamp
        });
        NodeInfo memory node = NodeInfo({
            nodeAddress: caller,
            nodeParent: parent[caller],
            stakeYears: stakeYear,
            tokenInfo: token
        });

        nodes[caller] = node;

        emit NodeStatusChange(caller, parent[caller], newItemId, "Mint", block.timestamp);

        return newItemId;
    }

    function userFetchToken(
        uint64 tokenId,
        address receiver
    )
    public
    nonReentrant
    {
        address caller = tx.accounts.dataAccount.key;
        require(tokenOwner[tokenId] == caller, "Token Owner not Correct!");
        require(!locked, "Token Can not be fetch currently!");
        safeTransferFrom(address(this), receiver, tokenId);
        emit NodeStatusChange(caller, parent[caller], tokenId, "Fetch", block.timestamp);
    }

    function getTokenOwner(uint64 tokenId) public view returns (address) {
        return tokenOwner[tokenId];
    }

    function ownerOf(uint64 tokenId) public override view returns (address) {
        address currentOwner = super.ownerOf(tokenId);
        if (currentOwner == address(this)) return tokenOwner[tokenId];
        else return super.ownerOf(tokenId);
    }

    function getAddressInfo(address userAddress) public view returns (NodeInfo memory) {
        return nodes[userAddress];
    }

    function AddressMinted(address userAddress) public view returns (bool) {
        return _mintedAddresses[userAddress];
    }

    function getNodesInfo() public view returns (uint64, uint64, uint64, uint64) {
        uint64 currentTokenId = _tokenIds;
        uint64 nextPrice = calculatePrice(currentTokenId + 1);
        return (nextPrice, currentTokenId + 1, currentTokenId, mintPrice);
    }

    function uint256ToString(uint64 value) public pure returns (string memory) {
        if (value == 0) {
            return "0";
        }
        uint64 temp = value;
        uint64 digits;
        while (temp != 0) {
            temp /= 10;
            digits++;
        }
        bytes memory buffer = new bytes(digits);
        while (value != 0) {
            digits -= 1;
            buffer[digits] = bytes1(uint8(48 + uint8(value % 10)));
            value /= 10;
        }
        return string(buffer);
    }

    function getChallenge(uint64 timestamp, bytes32 nonce, address parentAddress, address userAddress) public pure returns (bytes32) {
        bytes32 challenge = keccak256(abi.encodePacked(userAddress, timestamp, nonce, parentAddress));
        return challenge;
    }

    function verified(
        address expectedSigner,
        bytes32 messageHash,
        bytes memory signature
    ) public pure returns (bool) {
        bytes32 ethSignedMessageHash = MessageHashUtils.toEthSignedMessageHash(messageHash);
        address recoveredSigner = ECDSA.recover(ethSignedMessageHash, signature);
        return (recoveredSigner == expectedSigner);
    }

    function getEthSignedMessageHash(bytes32 _messageHash) private pure returns (bytes32) {
        return keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", _messageHash));
    }

    modifier notContract() {
        _;
    }

    function _isContract(address addr) internal view returns (bool) {
        return false;
    }

    function calculatePrice(uint64 id) public view returns (uint64) {
        require(id <= MAX_ID, "ID exceeds maximum limit");
        uint64 priceLevel = ((id - 1) / ID_INCREMENT) + 1;
        uint64 power = 1;
        for (uint64 i = 0; i < tokenDecimals; i++) {
            power *= 10;
        }
        return priceLevel * PRICE_INCREMENT * power;
    }
}