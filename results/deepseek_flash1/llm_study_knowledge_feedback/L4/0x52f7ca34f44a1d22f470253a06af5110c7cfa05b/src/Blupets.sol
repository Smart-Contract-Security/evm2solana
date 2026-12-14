// SPDX-License-Identifier: MIT
pragma solidity ^0.8.17;

import {solana} from "solana";

interface IBlupetsCore {
    function ownerOf(uint256 tokenId) external view returns (address);
}

interface IBlupetsRenderer {
    function tokenURI(uint256 tokenId) external view returns (string memory);
}

struct TokenState {
    uint8 stage;
    uint8 generation;
    uint16 traits;
    uint32 birthTime;
    uint64 dna;
}

contract Blupets {
    uint256 public constant BLUPETS_MAX_SUPPLY = 8192;
    bytes4 internal constant ERC4906_INTERFACE_ID = 0x49064906;
    uint256 public constant MAX_BATCH_TRANSFER = 50;

    IBlupetsRenderer public renderer;

    mapping(uint256 => TokenState) private _states;
    mapping(address => bool) public isEngine;
    mapping(address => bool) public metadataUpdaters;
    mapping(uint256 => bool) public isTokenLocked;
    mapping(uint256 => address) public tokenLockEngine;
    mapping(uint256 => bool) private _engineBurning;

    address private _owner;
    uint256 internal _maxSupply;

    // ERC721A storage
    mapping(uint256 => address) private _owners;
    mapping(address => uint256) private _balances;
    mapping(uint256 => address) private _tokenApprovals;
    mapping(address => mapping(address => bool)) private _operatorApprovals;
    uint256 private _currentIndex;
    string private _name;
    string private _symbol;

    event EngineUpdated(address indexed engine, bool allowed);
    event RendererUpdated(address indexed renderer);
    event MetadataUpdaterUpdated(address indexed updater, bool allowed);
    event MetadataUpdate(uint256 indexed tokenId);
    event BatchMetadataUpdate(uint256 fromTokenId, uint256 toTokenId);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    event Transfer(address indexed from, address indexed to, uint256 indexed tokenId);
    event Approval(address indexed owner, address indexed approved, uint256 indexed tokenId);
    event ApprovalForAll(address indexed owner, address indexed operator, bool approved);

    constructor(string memory name_, string memory symbol_, address admin, address renderer_, address[] memory allowedSeaDrop)
    {
        if (bytes(name_).length == 0 || bytes(symbol_).length == 0) revert("InvalidCollectionMetadata");
        if (admin == address(0)) revert("InvalidOwner");
        _transferOwnership(admin);
        _maxSupply = BLUPETS_MAX_SUPPLY;
        _name = name_;
        _symbol = symbol_;
        _currentIndex = 1;
        _setRenderer(renderer_);
    }

    modifier onlyOwner() {
        if (tx.accounts.signer.key != _owner) revert("InvalidOwner");
        _;
    }

    modifier onlyEngine() {
        if (!isEngine[tx.accounts.signer.key]) revert("NotEngine");
        _;
    }

    modifier onlyMetadataUpdater() {
        if (!isEngine[tx.accounts.signer.key] && !metadataUpdaters[tx.accounts.signer.key] && tx.accounts.signer.key != _owner) {
            revert("NotMetadataUpdater");
        }
        _;
    }

    function name() public view returns (string memory) {
        return _name;
    }

    function symbol() public view returns (string memory) {
        return _symbol;
    }

    function totalSupply() public view returns (uint256) {
        return _currentIndex - 1;
    }

    function balanceOf(address owner) public view returns (uint256) {
        if (owner == address(0)) revert("BalanceQueryForZeroAddress");
        return _balances[owner];
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function transferOwnership(address newOwner) external onlyOwner {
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
        if (tokenId >= _currentIndex) revert("OwnerQueryForNonexistentToken");
        address owner = _owners[tokenId];
        if (owner == address(0)) revert("OwnerQueryForNonexistentToken");
        return owner;
    }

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
        tokenLockEngine[tokenId] = tx.accounts.signer.key;
    }

    function unlockToken(uint256 tokenId) external onlyEngine {
        ownerOf(tokenId);
        if (tokenLockEngine[tokenId] != tx.accounts.signer.key) revert("InvalidLockOwner");
        isTokenLocked[tokenId] = false;
        delete tokenLockEngine[tokenId];
    }

    function evolve(uint256 tokenId, TokenState calldata nextState) external onlyEngine {
        ownerOf(tokenId);
        if (tokenLockEngine[tokenId] != tx.accounts.signer.key) revert("InvalidLockOwner");
        _states[tokenId] = nextState;
        isTokenLocked[tokenId] = false;
        delete tokenLockEngine[tokenId];
        emit MetadataUpdate(tokenId);
    }

    function burnForMerge(uint256 tokenId) external onlyEngine {
        ownerOf(tokenId);
        if (tokenLockEngine[tokenId] != tx.accounts.signer.key) revert("InvalidLockOwner");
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

    function supportsInterface(bytes4 interfaceId) public view returns (bool) {
        return interfaceId == ERC4906_INTERFACE_ID || 
               interfaceId == 0x80ac58cd || // ERC721
               interfaceId == 0x5b5e139f || // ERC721Metadata
               interfaceId == 0x01ffc9a7;   // ERC165
    }

    function approve(address to, uint256 tokenId) public {
        address owner = ownerOf(tokenId);
        if (tx.accounts.signer.key != owner && !isApprovedForAll(owner, tx.accounts.signer.key)) {
            revert("ApprovalCallerNotOwnerNorApproved");
        }
        _tokenApprovals[tokenId] = to;
        emit Approval(owner, to, tokenId);
    }

    function getApproved(uint256 tokenId) public view returns (address) {
        if (!_exists(tokenId)) revert("ApprovalQueryForNonexistentToken");
        return _tokenApprovals[tokenId];
    }

    function setApprovalForAll(address operator, bool approved) public {
        _operatorApprovals[tx.accounts.signer.key][operator] = approved;
        emit ApprovalForAll(tx.accounts.signer.key, operator, approved);
    }

    function isApprovedForAll(address owner, address operator) public view returns (bool) {
        return _operatorApprovals[owner][operator];
    }

    function transferFrom(address from, address to, uint256 tokenId) public {
        if (!_isApprovedOrOwner(tx.accounts.signer.key, tokenId)) revert("TransferCallerNotOwnerNorApproved");
        _transfer(from, to, tokenId);
    }

    function safeTransferFrom(address from, address to, uint256 tokenId) public {
        safeTransferFrom(from, to, tokenId, "");
    }

    function safeTransferFrom(address from, address to, uint256 tokenId, bytes memory data) public {
        if (!_isApprovedOrOwner(tx.accounts.signer.key, tokenId)) revert("TransferCallerNotOwnerNorApproved");
        _safeTransfer(from, to, tokenId, data);
    }

    function _safeTransfer(address from, address to, uint256 tokenId, bytes memory data) internal {
        _transfer(from, to, tokenId);
        if (to.code.length > 0) {
            // Check if recipient is a contract and implements onERC721Received
            // Simplified for Solana - skip contract check
        }
    }

    function _transfer(address from, address to, uint256 tokenId) internal {
        if (from != ownerOf(tokenId)) revert("TransferFromIncorrectOwner");
        if (to == address(0)) revert("TransferToZeroAddress");
        _beforeTokenTransfers(from, to, tokenId, 1);
        _balances[from] -= 1;
        _balances[to] += 1;
        _owners[tokenId] = to;
        delete _tokenApprovals[tokenId];
        emit Transfer(from, to, tokenId);
    }

    function _burn(uint256 tokenId, bool approvalCheck) internal {
        address owner = ownerOf(tokenId);
        _beforeTokenTransfers(owner, address(0), tokenId, 1);
        _balances[owner] -= 1;
        delete _owners[tokenId];
        delete _tokenApprovals[tokenId];
        emit Transfer(owner, address(0), tokenId);
    }

    function _exists(uint256 tokenId) internal view returns (bool) {
        return tokenId < _currentIndex && _owners[tokenId] != address(0);
    }

    function _isApprovedOrOwner(address spender, uint256 tokenId) internal view returns (bool) {
        address owner = ownerOf(tokenId);
        return (spender == owner || isApprovedForAll(owner, spender) || getApproved(tokenId) == spender);
    }

    function _beforeTokenTransfers(address from, address to, uint256 startTokenId, uint256 quantity) internal {
        if (from == address(0)) return;

        for (uint256 i = 0; i < quantity; i++) {
            uint256 tokenId = startTokenId + i;
            if (isTokenLocked[tokenId] && !_engineBurning[tokenId]) revert("TokenLocked");
        }
    }

    function _setRenderer(address renderer_) internal {
        if (renderer_.code.length == 0) revert("InvalidRenderer");
        renderer = IBlupetsRenderer(renderer_);
        emit RendererUpdated(renderer_);
    }
}