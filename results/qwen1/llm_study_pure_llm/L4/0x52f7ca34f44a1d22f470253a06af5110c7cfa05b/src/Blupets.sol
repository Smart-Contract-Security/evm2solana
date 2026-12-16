// SPDX-License-Identifier: MIT
pragma solidity ^0.8.17;

interface IBlupetsRenderer {
    function tokenURI(uint256 tokenId) external view returns (string memory);
}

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

    IBlupetsRenderer public renderer;

    mapping(uint256 => TokenState) private _states;
    mapping(address => bool) public isEngine;
    mapping(address => bool) public metadataUpdaters;
    mapping(uint256 => bool) public isTokenLocked;
    mapping(uint256 => address) public tokenLockEngine;
    mapping(uint256 => bool) private _engineBurning;
    mapping(uint256 => address) private _owners;
    mapping(address => uint256) private _balances;

    event EngineUpdated(address indexed engine, bool allowed);
    event RendererUpdated(address indexed renderer);
    event MetadataUpdaterUpdated(address indexed updater, bool allowed);
    event MetadataUpdate(uint256 indexed tokenId);
    event BatchMetadataUpdate(uint256 fromTokenId, uint256 toTokenId);
    event Transfer(address indexed from, address indexed to, uint256 indexed tokenId);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    error NotEngine();
    error NotMetadataUpdater();
    error TokenLocked();
    error RendererMissing();
    error InvalidRenderer();
    error InvalidOwner();
    error InvalidMetadataRange();
    error InvalidCollectionMetadata();
    error InvalidBatchTransferSize();
    error InvalidLockOwner();
    error NotOwner();
    error TokenDoesNotExist();
    error TransferToZeroAddress();
    error NotApproved();

    constructor(string memory name_, string memory symbol_, address admin, address renderer_, address[] memory allowedSeaDrop) {
        if (bytes(name_).length == 0 || bytes(symbol_).length == 0) revert InvalidCollectionMetadata();
        if (admin == address(0)) revert InvalidOwner();
        _name = name_;
        _symbol = symbol_;
        _transferOwnership(admin);
        _maxSupply = BLUPETS_MAX_SUPPLY;
        _setRenderer(renderer_);
        _currentIndex = 1;
    }

    modifier onlyOwner() {
        if (msg.sender != _owner) revert NotOwner();
        _;
    }

    modifier onlyEngine() {
        if (!isEngine[msg.sender]) revert NotEngine();
        _;
    }

    modifier onlyMetadataUpdater() {
        if (!isEngine[msg.sender] && !metadataUpdaters[msg.sender] && msg.sender != _owner) {
            revert NotMetadataUpdater();
        }
        _;
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function name() public view returns (string memory) {
        return _name;
    }

    function symbol() public view returns (string memory) {
        return _symbol;
    }

    function balanceOf(address account) public view returns (uint256) {
        return _balances[account];
    }

    function tokenState(uint256 tokenId) external view returns (TokenState memory) {
        ownerOf(tokenId);
        return _states[tokenId];
    }

    function ownerOf(uint256 tokenId) public view returns (address) {
        address tokenOwner = _owners[tokenId];
        if (tokenOwner == address(0)) revert TokenDoesNotExist();
        return tokenOwner;
    }

    function tokenURI(uint256 tokenId) public view returns (string memory) {
        ownerOf(tokenId);
        if (address(renderer) == address(0)) revert RendererMissing();
        return renderer.tokenURI(tokenId);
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
        if (tokenLockEngine[tokenId] != address(0)) revert TokenLocked();
        isTokenLocked[tokenId] = true;
        tokenLockEngine[tokenId] = msg.sender;
    }

    function unlockToken(uint256 tokenId) external onlyEngine {
        ownerOf(tokenId);
        if (tokenLockEngine[tokenId] != msg.sender) revert InvalidLockOwner();
        isTokenLocked[tokenId] = false;
        delete tokenLockEngine[tokenId];
    }

    function evolve(uint256 tokenId, TokenState calldata nextState) external onlyEngine {
        ownerOf(tokenId);
        if (tokenLockEngine[tokenId] != msg.sender) revert InvalidLockOwner();
        _states[tokenId] = nextState;
        isTokenLocked[tokenId] = false;
        delete tokenLockEngine[tokenId];
        emit MetadataUpdate(tokenId);
    }

    function burnForMerge(uint256 tokenId) external onlyEngine {
        ownerOf(tokenId);
        if (tokenLockEngine[tokenId] != msg.sender) revert InvalidLockOwner();
        _engineBurning[tokenId] = true;
        _burn(tokenId);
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
            revert InvalidMetadataRange();
        }
        emit BatchMetadataUpdate(fromTokenId, toTokenId);
    }

    function transferFrom(address from, address to, uint256 tokenId) public {
        if (to == address(0)) revert TransferToZeroAddress();
        address tokenOwner = ownerOf(tokenId);
        if (tokenOwner != from) revert InvalidOwner();
        if (msg.sender != from && msg.sender != _owner) revert NotApproved();
        _beforeTokenTransfers(from, to, tokenId, 1);
        _balances[from] -= 1;
        _balances[to] += 1;
        _owners[tokenId] = to;
        emit Transfer(from, to, tokenId);
    }

    function safeTransferFrom(address from, address to, uint256 tokenId) public {
        transferFrom(from, to, tokenId);
    }

    function safeTransferFrom(address from, address to, uint256 tokenId, bytes memory data) public {
        transferFrom(from, to, tokenId);
    }

    function batchTransferFrom(address from, address to, uint256[] calldata tokenIds) external {
        uint256 count = tokenIds.length;
        if (count == 0 || count > MAX_BATCH_TRANSFER) revert InvalidBatchTransferSize();
        for (uint256 i = 0; i < count; i++) {
            transferFrom(from, to, tokenIds[i]);
        }
    }

    function safeBatchTransferFrom(address from, address to, uint256[] calldata tokenIds) external {
        safeBatchTransferFrom(from, to, tokenIds, "");
    }

    function safeBatchTransferFrom(address from, address to, uint256[] calldata tokenIds, bytes memory data) public {
        uint256 count = tokenIds.length;
        if (count == 0 || count > MAX_BATCH_TRANSFER) revert InvalidBatchTransferSize();
        for (uint256 i = 0; i < count; i++) {
            safeTransferFrom(from, to, tokenIds[i], data);
        }
    }

    function supportsInterface(bytes4 interfaceId) public pure returns (bool) {
        return interfaceId == ERC4906_INTERFACE_ID || interfaceId == 0x80ac58cd || interfaceId == 0x01ffc9a7;
    }

    function mint(address to, uint256 quantity) external onlyOwner {
        if (_currentIndex + quantity > _maxSupply + 1) revert InvalidBatchTransferSize();
        for (uint256 i = 0; i < quantity; i++) {
            uint256 tokenId = _currentIndex;
            _beforeTokenTransfers(address(0), to, tokenId, 1);
            _owners[tokenId] = to;
            _balances[to] += 1;
            emit Transfer(address(0), to, tokenId);
            _currentIndex += 1;
        }
    }

    function _burn(uint256 tokenId) internal {
        address tokenOwner = ownerOf(tokenId);
        _beforeTokenTransfers(tokenOwner, address(0), tokenId, 1);
        _balances[tokenOwner] -= 1;
        delete _owners[tokenId];
        emit Transfer(tokenOwner, address(0), tokenId);
    }

    function _beforeTokenTransfers(address from, address to, uint256 startTokenId, uint256 quantity) internal view {
        if (from == address(0)) return;
        for (uint256 i = 0; i < quantity; i++) {
            uint256 tokenId = startTokenId + i;
            if (isTokenLocked[tokenId] && !_engineBurning[tokenId]) revert TokenLocked();
        }
    }

    function _setRenderer(address renderer_) internal {
        renderer = IBlupetsRenderer(renderer_);
        emit RendererUpdated(renderer_);
    }

    function _transferOwnership(address newOwner) internal {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }
}