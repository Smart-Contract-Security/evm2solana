// SPDX-License-Identifier: MIT
pragma solidity ^0.8.17;

@program_id("B1upetsXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX")
contract Blupets {
    uint256 public constant BLUPETS_MAX_SUPPLY = 8192;
    bytes4 internal constant ERC4906_INTERFACE_ID = 0x49064906;
    uint256 public constant MAX_BATCH_TRANSFER = 50;

    struct TokenState {
        uint256 value;
    }

    string private _name;
    string private _symbol;
    address private _owner;
    uint256 internal _maxSupply;
    uint256 private _currentIndex;

    address public renderer;

    mapping(uint256 => address) private _owners;
    mapping(address => uint256) private _balances;
    mapping(uint256 => address) private _tokenApprovals;
    mapping(address => mapping(address => bool)) private _operatorApprovals;
    mapping(uint256 => TokenState) private _states;
    mapping(address => bool) public isEngine;
    mapping(address => bool) public metadataUpdaters;
    mapping(uint256 => bool) public isTokenLocked;
    mapping(uint256 => address) public tokenLockEngine;
    mapping(uint256 => bool) private _engineBurning;

    event EngineUpdated(address indexed engine, bool allowed);
    event RendererUpdated(address indexed renderer);
    event MetadataUpdaterUpdated(address indexed updater, bool allowed);
    event MetadataUpdate(uint256 indexed tokenId);
    event BatchMetadataUpdate(uint256 fromTokenId, uint256 toTokenId);
    event Transfer(address indexed from, address indexed to, uint256 indexed tokenId);
    event Approval(address indexed owner, address indexed approved, uint256 indexed tokenId);
    event ApprovalForAll(address indexed owner, address indexed operator, bool approved);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    @payer(payer)
    constructor(string memory name_, string memory symbol_, address admin, address renderer_, address[] memory allowedSeaDrop, address payer) {
        if (bytes(name_).length == 0 || bytes(symbol_).length == 0) revert("InvalidCollectionMetadata");
        if (admin == address(0)) revert("InvalidOwner");
        _name = name_;
        _symbol = symbol_;
        _transferOwnership(admin);
        _maxSupply = BLUPETS_MAX_SUPPLY;
        _setRenderer(renderer_);
        _currentIndex = 1;
    }

    function _msgSender() internal view returns (address) {
        return tx.accounts[0].key;
    }

    modifier onlyOwner() {
        if (_owner != _msgSender()) revert("OwnableUnauthorizedAccount");
        _;
    }

    modifier onlyEngine() {
        if (!isEngine[_msgSender()]) revert("NotEngine");
        _;
    }

    modifier onlyMetadataUpdater() {
        if (!isEngine[_msgSender()] && !metadataUpdaters[_msgSender()] && _msgSender() != owner()) {
            revert("NotMetadataUpdater");
        }
        _;
    }

    function owner() public view virtual returns (address) {
        return _owner;
    }

    function renounceOwnership() public virtual onlyOwner {
        _transferOwnership(address(0));
    }

    function transferOwnership(address newOwner) public virtual onlyOwner {
        if (newOwner == address(0)) revert("InvalidOwner");
        _transferOwnership(newOwner);
    }

    function _transferOwnership(address newOwner) internal virtual {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }

    function balanceOf(address owner_) public view virtual returns (uint256) {
        if (owner_ == address(0)) revert("ERC721InvalidReceiver");
        return _balances[owner_];
    }

    function ownerOf(uint256 tokenId) public view virtual returns (address) {
        address tokenOwner = _owners[tokenId];
        if (tokenOwner == address(0)) revert("ERC721NonexistentToken");
        return tokenOwner;
    }

    function name() public view virtual returns (string memory) {
        return _name;
    }

    function symbol() public view virtual returns (string memory) {
        return _symbol;
    }

    function approve(address to, uint256 tokenId) public virtual {
        address tokenOwner = ownerOf(tokenId);
        if (to == tokenOwner) revert("ERC721InvalidApprover");
        if (_msgSender() != tokenOwner && !isApprovedForAll(tokenOwner, _msgSender())) {
            revert("ERC721InsufficientApproval");
        }
        _approve(to, tokenId);
    }

    function getApproved(uint256 tokenId) public view virtual returns (address) {
        ownerOf(tokenId);
        return _tokenApprovals[tokenId];
    }

    function setApprovalForAll(address operator, bool approved) public virtual {
        if (operator == address(0)) revert("ERC721InvalidOperator");
        _operatorApprovals[_msgSender()][operator] = approved;
        emit ApprovalForAll(_msgSender(), operator, approved);
    }

    function isApprovedForAll(address owner_, address operator) public view virtual returns (bool) {
        return _operatorApprovals[owner_][operator];
    }

    function transferFrom(address from, address to, uint256 tokenId) public virtual {
        if (to == address(0)) revert("ERC721InvalidReceiver");
        address tokenOwner = ownerOf(tokenId);
        if (tokenOwner != from) revert("ERC721IncorrectOwner");
        if (_msgSender() != from && !isApprovedForAll(from, _msgSender()) && getApproved(tokenId) != _msgSender()) {
            revert("ERC721InsufficientApproval");
        }
        _beforeTokenTransfers(from, to, tokenId, 1);
        _approve(address(0), tokenId);
        unchecked {
            _balances[from] -= 1;
            _balances[to] += 1;
        }
        _owners[tokenId] = to;
        emit Transfer(from, to, tokenId);
    }

    function safeTransferFrom(address from, address to, uint256 tokenId) public virtual {
        safeTransferFrom(from, to, tokenId, "");
    }

    function safeTransferFrom(address from, address to, uint256 tokenId, bytes memory data) public virtual {
        transferFrom(from, to, tokenId);
    }

    function _approve(address to, uint256 tokenId) internal virtual {
        _tokenApprovals[tokenId] = to;
        emit Approval(ownerOf(tokenId), to, tokenId);
    }

    function _mint(address to) internal virtual {
        if (to == address(0)) revert("ERC721InvalidReceiver");
        if (_currentIndex > _maxSupply) revert("Exceeds max supply");
        uint256 tokenId = _currentIndex;
        _beforeTokenTransfers(address(0), to, tokenId, 1);
        unchecked {
            _balances[to] += 1;
        }
        _owners[tokenId] = to;
        _currentIndex += 1;
        emit Transfer(address(0), to, tokenId);
    }

    function _burn(uint256 tokenId, bool) internal virtual {
        address tokenOwner = ownerOf(tokenId);
        _beforeTokenTransfers(tokenOwner, address(0), tokenId, 1);
        _approve(address(0), tokenId);
        unchecked {
            _balances[tokenOwner] -= 1;
        }
        delete _owners[tokenId];
        emit Transfer(tokenOwner, address(0), tokenId);
    }

    function tokenState(uint256 tokenId) external view returns (TokenState memory) {
        ownerOf(tokenId);
        return _states[tokenId];
    }

    function tokenURI(uint256 tokenId) public view virtual returns (string memory) {
        ownerOf(tokenId);
        if (renderer == address(0)) revert("RendererMissing");
        return "";
    }

    function setEngine(address engine, bool allowed) external onlyOwner {
        isEngine[engine] = allowed;
        emit EngineUpdated(engine, allowed);
    }

    function setRenderer(address renderer_) external onlyOwner {
        _setRenderer(renderer_);
        emit BatchMetadataUpdate(1, BLUPETS_MAX_SUPPLY);
    }

    function setMetadataUpdater(address updater, bool allowed) external onlyOwner {
        metadataUpdaters[updater] = allowed;
        emit MetadataUpdaterUpdated(updater, allowed);
    }

    function lockToken(uint256 tokenId) external onlyEngine {
        ownerOf(tokenId);
        if (tokenLockEngine[tokenId] != address(0)) revert("TokenLocked");
        isTokenLocked[tokenId] = true;
        tokenLockEngine[tokenId] = _msgSender();
    }

    function unlockToken(uint256 tokenId) external onlyEngine {
        ownerOf(tokenId);
        if (tokenLockEngine[tokenId] != _msgSender()) revert("InvalidLockOwner");
        isTokenLocked[tokenId] = false;
        delete tokenLockEngine[tokenId];
    }

    function evolve(uint256 tokenId, TokenState calldata nextState) external onlyEngine {
        ownerOf(tokenId);
        if (tokenLockEngine[tokenId] != _msgSender()) revert("InvalidLockOwner");
        _states[tokenId] = nextState;
        isTokenLocked[tokenId] = false;
        delete tokenLockEngine[tokenId];
        emit MetadataUpdate(tokenId);
    }

    function burnForMerge(uint256 tokenId) external onlyEngine {
        ownerOf(tokenId);
        if (tokenLockEngine[tokenId] != _msgSender()) revert("InvalidLockOwner");
        _engineBurning[tokenId] = true;
        _burn(tokenId, false);
        _engineBurning[tokenId] = false;
        delete isTokenLocked[tokenId];
        delete tokenLockEngine[tokenId];
        delete _states[tokenId];
    }

    function notifyMetadataUpdate(uint256 tokenId) external onlyMetadataUpdater {
        ownerOf(tokenId);
        emit MetadataUpdate(tokenId);
    }

    function notifyBatchMetadataUpdate(uint256 fromTokenId, uint256 toTokenId) external onlyMetadataUpdater {
        if (fromTokenId == 0 || fromTokenId > toTokenId || toTokenId > BLUPETS_MAX_SUPPLY) {
            revert("InvalidMetadataRange");
        }
        emit BatchMetadataUpdate(fromTokenId, toTokenId);
    }

    function batchTransferFrom(address from, address to, uint256[] calldata tokenIds) external {
        uint256 count = tokenIds.length;
        if (count == 0 || count > MAX_BATCH_TRANSFER) revert("InvalidBatchTransferSize");

        for (uint256 i = 0; i < count; i++) {
            transferFrom(from, to, tokenIds[i]);
        }
    }

    function safeBatchTransferFrom(address from, address to, uint256[] calldata tokenIds) external {
        safeBatchTransferFrom(from, to, tokenIds, "");
    }

    function safeBatchTransferFrom(address from, address to, uint256[] calldata tokenIds, bytes memory data) public {
        uint256 count = tokenIds.length;
        if (count == 0 || count > MAX_BATCH_TRANSFER) revert("InvalidBatchTransferSize");

        for (uint256 i = 0; i < count; i++) {
            safeTransferFrom(from, to, tokenIds[i], data);
        }
    }

    function supportsInterface(bytes4 interfaceId) public view virtual returns (bool) {
        return interfaceId == ERC4906_INTERFACE_ID ||
               interfaceId == 0x80ac58cd ||
               interfaceId == 0x5b5e139f ||
               interfaceId == 0x01ffc9a7;
    }

    function _beforeTokenTransfers(address from, address to, uint256 startTokenId, uint256 quantity) internal virtual {
        if (from == address(0)) return;

        for (uint256 i = 0; i < quantity; i++) {
            uint256 tokenId = startTokenId + i;
            if (isTokenLocked[tokenId] && !_engineBurning[tokenId]) revert("TokenLocked");
        }
    }

    function _setRenderer(address renderer_) internal {
        renderer = renderer_;
        emit RendererUpdated(renderer_);
    }
}