// SPDX-License-Identifier: MIT
pragma solidity ^0.8.17;

import {IBlupetsCore} from "./IBlupetsCore.sol";
import {IBlupetsRenderer} from "./IBlupetsRenderer.sol";

contract Blupets is IBlupetsCore {
    uint256 public constant BLUPETS_MAX_SUPPLY = 8192;
    bytes4 internal constant ERC4906_INTERFACE_ID = 0x49064906;
    uint256 public constant MAX_BATCH_TRANSFER = 50;

    IBlupetsRenderer public renderer;

    struct TokenState {
        uint256 state;
    }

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

    address private _owner;
    uint256 internal _maxSupply;

    // Token ownership tracking
    mapping(uint256 => address) private _owners;
    mapping(address => uint256) private _balances;
    mapping(uint256 => address) private _tokenApprovals;
    mapping(address => mapping(address => bool)) private _operatorApprovals;

    constructor(string memory name_, string memory symbol_, address admin, address renderer_, address[] memory allowedSeaDrop)
    {
        if (bytes(name_).length == 0 || bytes(symbol_).length == 0) revert InvalidCollectionMetadata();
        if (admin == address(0)) revert InvalidOwner();
        _transferOwnership(admin);
        _maxSupply = BLUPETS_MAX_SUPPLY;
        _setRenderer(renderer_);
    }

    modifier onlyOwner() {
        if (tx.accounts[0].data.read_address(0) != _owner) revert InvalidOwner();
        _;
    }

    modifier onlyEngine() {
        if (!isEngine[tx.accounts[0].data.read_address(0)]) revert NotEngine();
        _;
    }

    modifier onlyMetadataUpdater() {
        if (!isEngine[tx.accounts[0].data.read_address(0)] && !metadataUpdaters[tx.accounts[0].data.read_address(0)] && tx.accounts[0].data.read_address(0) != _owner) {
            revert NotMetadataUpdater();
        }
        _;
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function _transferOwnership(address newOwner) internal {
        _owner = newOwner;
    }

    function tokenState(uint256 tokenId) external view returns (TokenState memory) {
        ownerOf(tokenId);
        return _states[tokenId];
    }

    function ownerOf(uint256 tokenId) public view returns (address) {
        address owner_ = _owners[tokenId];
        if (owner_ == address(0)) revert InvalidOwner();
        return owner_;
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
        tokenLockEngine[tokenId] = tx.accounts[0].data.read_address(0);
    }

    function unlockToken(uint256 tokenId) external onlyEngine {
        ownerOf(tokenId);
        if (tokenLockEngine[tokenId] != tx.accounts[0].data.read_address(0)) revert InvalidLockOwner();
        isTokenLocked[tokenId] = false;
        delete tokenLockEngine[tokenId];
    }

    function evolve(uint256 tokenId, TokenState calldata nextState) external onlyEngine {
        ownerOf(tokenId);
        if (tokenLockEngine[tokenId] != tx.accounts[0].data.read_address(0)) revert InvalidLockOwner();
        _states[tokenId] = nextState;
        isTokenLocked[tokenId] = false;
        delete tokenLockEngine[tokenId];
        emit MetadataUpdate(tokenId);
    }

    function burnForMerge(uint256 tokenId) external onlyEngine {
        ownerOf(tokenId);
        if (tokenLockEngine[tokenId] != tx.accounts[0].data.read_address(0)) revert InvalidLockOwner();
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
            revert InvalidMetadataRange();
        }
        emit BatchMetadataUpdate(fromTokenId, toTokenId);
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

    function supportsInterface(bytes4 interfaceId) public view returns (bool) {
        return interfaceId == ERC4906_INTERFACE_ID || interfaceId == 0x80ac58cd || interfaceId == 0x5b5e139f || interfaceId == 0x01ffc9a7;
    }

    function _beforeTokenTransfers(address from, address to, uint256 startTokenId, uint256 quantity) internal {
        if (from == address(0)) return;

        for (uint256 i = 0; i < quantity; i++) {
            uint256 tokenId = startTokenId + i;
            if (isTokenLocked[tokenId] && !_engineBurning[tokenId]) revert TokenLocked();
        }
    }

    function _setRenderer(address renderer_) internal {
        if (renderer_ == address(0)) revert InvalidRenderer();
        renderer = IBlupetsRenderer(renderer_);
        emit RendererUpdated(renderer_);
    }

    // ERC721 functions
    function balanceOf(address owner_) public view returns (uint256) {
        if (owner_ == address(0)) revert InvalidOwner();
        return _balances[owner_];
    }

    function transferFrom(address from, address to, uint256 tokenId) public {
        address owner_ = ownerOf(tokenId);
        if (from != owner_) revert InvalidOwner();
        if (to == address(0)) revert InvalidOwner();
        
        address caller = tx.accounts[0].data.read_address(0);
        if (caller != owner_ && !_operatorApprovals[owner_][caller] && _tokenApprovals[tokenId] != caller) {
            revert InvalidOwner();
        }
        
        _beforeTokenTransfers(from, to, tokenId, 1);
        
        _balances[from] -= 1;
        _balances[to] += 1;
        _owners[tokenId] = to;
        
        delete _tokenApprovals[tokenId];
    }

    function safeTransferFrom(address from, address to, uint256 tokenId) public {
        safeTransferFrom(from, to, tokenId, "");
    }

    function safeTransferFrom(address from, address to, uint256 tokenId, bytes memory data) public {
        transferFrom(from, to, tokenId);
    }

    function approve(address to, uint256 tokenId) public {
        address owner_ = ownerOf(tokenId);
        address caller = tx.accounts[0].data.read_address(0);
        if (caller != owner_ && !_operatorApprovals[owner_][caller]) revert InvalidOwner();
        _tokenApprovals[tokenId] = to;
    }

    function setApprovalForAll(address operator, bool approved) public {
        address caller = tx.accounts[0].data.read_address(0);
        _operatorApprovals[caller][operator] = approved;
    }

    function getApproved(uint256 tokenId) public view returns (address) {
        ownerOf(tokenId);
        return _tokenApprovals[tokenId];
    }

    function isApprovedForAll(address owner_, address operator) public view returns (bool) {
        return _operatorApprovals[owner_][operator];
    }

    function _burn(uint256 tokenId, bool approvalCheck) internal {
        address owner_ = ownerOf(tokenId);
        _beforeTokenTransfers(owner_, address(0), tokenId, 1);
        
        _balances[owner_] -= 1;
        delete _owners[tokenId];
        delete _tokenApprovals[tokenId];
    }

    function _mint(address to, uint256 quantity) internal {
        if (to == address(0)) revert InvalidOwner();
        uint256 startTokenId = _nextTokenId();
        if (startTokenId + quantity > _maxSupply) revert InvalidOwner();
        
        _beforeTokenTransfers(address(0), to, startTokenId, quantity);
        
        _balances[to] += quantity;
        for (uint256 i = 0; i < quantity; i++) {
            _owners[startTokenId + i] = to;
        }
    }

    function _nextTokenId() internal view returns (uint256) {
        uint256 maxId = 0;
        for (uint256 i = 1; i <= BLUPETS_MAX_SUPPLY; i++) {
            if (_owners[i] != address(0)) {
                maxId = i;
            }
        }
        return maxId + 1;
    }
}