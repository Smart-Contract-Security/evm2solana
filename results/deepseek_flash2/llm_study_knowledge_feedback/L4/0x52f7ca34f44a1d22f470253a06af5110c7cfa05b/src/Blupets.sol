// SPDX-License-Identifier: MIT
pragma solidity ^0.8.17;

import "solana";
import {IBlupetsRenderer} from "./IBlupetsRenderer.sol";

contract Blupets {
    uint256 public constant BLUPETS_MAX_SUPPLY = 8192;
    bytes4 internal constant ERC4906_INTERFACE_ID = 0x49064906;
    uint256 public constant MAX_BATCH_TRANSFER = 50;

    IBlupetsRenderer public renderer;

    struct TokenState {
        uint8 stage;
        uint8 generation;
        uint8 variant;
        uint16 score;
        uint32 birthTime;
        uint32 lastEvolveTime;
        uint32 evolveCount;
        uint64 dna;
    }

    mapping(uint256 => TokenState) private _states;
    mapping(address => bool) public isEngine;
    mapping(address => bool) public metadataUpdaters;
    mapping(uint256 => bool) public isTokenLocked;
    mapping(uint256 => address) public tokenLockEngine;
    mapping(uint256 => bool) private _engineBurning;

    address private _owner;
    uint256 internal _maxSupply;

    event EngineUpdated(address indexed engine, bool allowed);
    event RendererUpdated(address indexed renderer);
    event MetadataUpdaterUpdated(address indexed updater, bool allowed);
    event MetadataUpdate(uint256 indexed tokenId);
    event BatchMetadataUpdate(uint256 fromTokenId, uint256 toTokenId);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    constructor(string memory name_, string memory symbol_, address admin, address renderer_, address[] memory allowedSeaDrop) {
        if (bytes(name_).length == 0 || bytes(symbol_).length == 0) revert("InvalidCollectionMetadata");
        if (admin == address(0)) revert("InvalidOwner");
        _transferOwnership(admin);
        _maxSupply = BLUPETS_MAX_SUPPLY;
        _setRenderer(renderer_);
    }

    modifier onlyOwner() {
        if (tx.accounts.dataAccount.owner != _owner) revert("InvalidOwner");
        _;
    }

    modifier onlyEngine() {
        if (!isEngine[tx.accounts.dataAccount.owner]) revert("NotEngine");
        _;
    }

    modifier onlyMetadataUpdater() {
        if (!isEngine[tx.accounts.dataAccount.owner] && !metadataUpdaters[tx.accounts.dataAccount.owner] && tx.accounts.dataAccount.owner != _owner) {
            revert("NotMetadataUpdater");
        }
        _;
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function transferOwnership(address newOwner) public onlyOwner {
        if (newOwner == address(0)) revert("InvalidOwner");
        _transferOwnership(newOwner);
    }

    function _transferOwnership(address newOwner) internal {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }

    function tokenState(uint256 tokenId) external view returns (TokenState memory) {
        ownerOf(tokenId);
        return _states[tokenId];
    }

    function ownerOf(uint256 tokenId) public view returns (address) {
        return _ownerOf(tokenId);
    }

    function _ownerOf(uint256 tokenId) internal view returns (address) {
        return _owners[tokenId];
    }

    mapping(uint256 => address) private _owners;
    mapping(uint256 => uint256) private _balances;
    mapping(address => uint256) private _ownedCount;

    function _mint(address to, uint256 quantity) internal {
        uint256 startTokenId = _currentIndex;
        for (uint256 i = 0; i < quantity; i++) {
            _owners[startTokenId + i] = to;
            _ownedCount[to]++;
        }
        _currentIndex += quantity;
    }

    function _burn(uint256 tokenId, bool) internal {
        address owner = _owners[tokenId];
        delete _owners[tokenId];
        _ownedCount[owner]--;
    }

    uint256 private _currentIndex;

    function tokenURI(uint256 tokenId) public view returns (string memory) {
        ownerOf(tokenId);
        if (address(renderer) == address(0)) revert("RendererMissing");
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
        if (tokenLockEngine[tokenId] != address(0)) revert("TokenLocked");
        isTokenLocked[tokenId] = true;
        tokenLockEngine[tokenId] = tx.accounts.dataAccount.owner;
    }

    function unlockToken(uint256 tokenId) external onlyEngine {
        ownerOf(tokenId);
        if (tokenLockEngine[tokenId] != tx.accounts.dataAccount.owner) revert("InvalidLockOwner");
        isTokenLocked[tokenId] = false;
        delete tokenLockEngine[tokenId];
    }

    function evolve(uint256 tokenId, TokenState calldata nextState) external onlyEngine {
        ownerOf(tokenId);
        if (tokenLockEngine[tokenId] != tx.accounts.dataAccount.owner) revert("InvalidLockOwner");
        _states[tokenId] = nextState;
        isTokenLocked[tokenId] = false;
        delete tokenLockEngine[tokenId];
        emit MetadataUpdate(tokenId);
    }

    function burnForMerge(uint256 tokenId) external onlyEngine {
        ownerOf(tokenId);
        if (tokenLockEngine[tokenId] != tx.accounts.dataAccount.owner) revert("InvalidLockOwner");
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

    function transferFrom(address from, address to, uint256 tokenId) public {
        address owner = _owners[tokenId];
        if (owner != from) revert("NotOwner");
        if (isTokenLocked[tokenId] && !_engineBurning[tokenId]) revert("TokenLocked");
        _owners[tokenId] = to;
        _ownedCount[from]--;
        _ownedCount[to]++;
    }

    function safeTransferFrom(address from, address to, uint256 tokenId, bytes memory data) public {
        transferFrom(from, to, tokenId);
    }

    function supportsInterface(bytes4 interfaceId) public view returns (bool) {
        return interfaceId == ERC4906_INTERFACE_ID;
    }

    function _beforeTokenTransfers(address from, address to, uint256 startTokenId, uint256 quantity) internal {
        if (from == address(0)) return;

        for (uint256 i = 0; i < quantity; i++) {
            uint256 tokenId = startTokenId + i;
            if (isTokenLocked[tokenId] && !_engineBurning[tokenId]) revert("TokenLocked");
        }
    }

    function _setRenderer(address renderer_) internal {
        if (renderer_ == address(0)) revert("InvalidRenderer");
        renderer = IBlupetsRenderer(renderer_);
        emit RendererUpdated(renderer_);
    }
}