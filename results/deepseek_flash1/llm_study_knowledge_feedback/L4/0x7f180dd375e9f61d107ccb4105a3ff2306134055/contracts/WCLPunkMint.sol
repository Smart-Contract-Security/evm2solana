// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import "solana";

/**
 * @title WCL Punk Mint
 * @dev Simple ERC-721 for minting CryptoPunk-style World Cup Legends NFTs
 */
contract WCLPunkMint {
    uint256 private _nextTokenId;
    uint256 public mintPrice = 150000; // 0.00015 SOL in lamports
    uint256 public maxSupply = 3200;
    mapping(address => uint256) public mintedPerWallet;
    uint256 public maxPerWallet = 3;
    address public owner;

    // Token metadata storage
    mapping(uint256 => string) private _tokenURIs;
    mapping(uint256 => address) private _owners;
    mapping(address => uint256) private _balances;
    mapping(uint256 => address) private _tokenApprovals;
    mapping(address => mapping(address => bool)) private _operatorApprovals;
    uint256[] private _allTokens;
    mapping(uint256 => uint256) private _allTokensIndex;
    mapping(address => uint256[]) private _ownedTokens;
    mapping(uint256 => uint256) private _ownedTokensIndex;

    constructor(@Payer address payer, address ownerAddr) {
        owner = ownerAddr;
    }

    modifier onlyOwner() {
        require(tx.accounts.owner.key == owner);
        _;
    }

    function mint(string memory uri) external payable {
        require(tx.accounts.payer.lamports >= mintPrice);
        require(_nextTokenId < maxSupply);
        require(mintedPerWallet[tx.accounts.payer.key] < maxPerWallet);

        uint256 tokenId = _nextTokenId++;
        _safeMint(tx.accounts.payer.key, tokenId);
        _setTokenURI(tokenId, uri);
        mintedPerWallet[tx.accounts.payer.key]++;
    }

    function totalMinted() external view returns (uint256) {
        return _nextTokenId;
    }

    function withdraw() external onlyOwner {
        // Transfer balance to owner
        address ownerAddr = owner;
        payable(ownerAddr).transfer(tx.accounts.this.lamports);
    }

    // ERC-721 functions
    function balanceOf(address account) external view returns (uint256) {
        require(account != address(0));
        return _balances[account];
    }

    function ownerOf(uint256 tokenId) external view returns (address) {
        address ownerAddr = _owners[tokenId];
        require(ownerAddr != address(0));
        return ownerAddr;
    }

    function safeTransferFrom(address from, address to, uint256 tokenId) external {
        safeTransferFrom(from, to, tokenId, "");
    }

    function safeTransferFrom(address from, address to, uint256 tokenId, bytes memory data) public {
        transferFrom(from, to, tokenId);
        require(_checkOnERC721Received(from, to, tokenId, data));
    }

    function transferFrom(address from, address to, uint256 tokenId) public {
        require(_isApprovedOrOwner(tx.accounts.payer.key, tokenId));
        _transfer(from, to, tokenId);
    }

    function approve(address to, uint256 tokenId) external {
        address ownerAddr = _owners[tokenId];
        require(tx.accounts.payer.key == ownerAddr || _operatorApprovals[ownerAddr][tx.accounts.payer.key]);
        _tokenApprovals[tokenId] = to;
    }

    function getApproved(uint256 tokenId) external view returns (address) {
        require(_owners[tokenId] != address(0));
        return _tokenApprovals[tokenId];
    }

    function setApprovalForAll(address operator, bool approved) external {
        _operatorApprovals[tx.accounts.payer.key][operator] = approved;
    }

    function isApprovedForAll(address account, address operator) external view returns (bool) {
        return _operatorApprovals[account][operator];
    }

    function tokenURI(uint256 tokenId) public view returns (string memory) {
        require(_owners[tokenId] != address(0));
        return _tokenURIs[tokenId];
    }

    function supportsInterface(bytes4 interfaceId) public pure returns (bool) {
        return interfaceId == 0x80ac58cd || // ERC721
               interfaceId == 0x5b5e139f || // ERC721Metadata
               interfaceId == 0x780e9d63 || // ERC721Enumerable
               interfaceId == 0x01ffc9a7;   // ERC165
    }

    // Enumerable functions
    function totalSupply() external view returns (uint256) {
        return _allTokens.length;
    }

    function tokenByIndex(uint256 index) external view returns (uint256) {
        require(index < _allTokens.length);
        return _allTokens[index];
    }

    function tokenOfOwnerByIndex(address account, uint256 index) external view returns (uint256) {
        require(index < _ownedTokens[account].length);
        return _ownedTokens[account][index];
    }

    // Internal functions
    function _safeMint(address to, uint256 tokenId) internal {
        _mint(to, tokenId);
        require(_checkOnERC721Received(address(0), to, tokenId, ""));
    }

    function _mint(address to, uint256 tokenId) internal {
        require(to != address(0));
        require(_owners[tokenId] == address(0));

        _owners[tokenId] = to;
        _balances[to]++;

        // Update enumerable
        _addTokenToAllTokensEnumeration(tokenId);
        _addTokenToOwnerEnumeration(to, tokenId);
    }

    function _transfer(address from, address to, uint256 tokenId) internal {
        require(_owners[tokenId] == from);
        require(to != address(0));

        // Clear approvals
        delete _tokenApprovals[tokenId];

        _balances[from]--;
        _balances[to]++;
        _owners[tokenId] = to;

        // Update enumerable
        _removeTokenFromOwnerEnumeration(from, tokenId);
        _addTokenToOwnerEnumeration(to, tokenId);
    }

    function _setTokenURI(uint256 tokenId, string memory uri) internal {
        require(_owners[tokenId] != address(0));
        _tokenURIs[tokenId] = uri;
    }

    function _isApprovedOrOwner(address spender, uint256 tokenId) internal view returns (bool) {
        address ownerAddr = _owners[tokenId];
        require(ownerAddr != address(0));
        return (spender == ownerAddr || _tokenApprovals[tokenId] == spender || _operatorApprovals[ownerAddr][spender]);
    }

    function _checkOnERC721Received(address from, address to, uint256 tokenId, bytes memory data) internal returns (bool) {
        // Since we don't have IERC721Receiver on Solana, always return true
        return true;
    }

    // Enumerable helpers
    function _addTokenToAllTokensEnumeration(uint256 tokenId) internal {
        _allTokensIndex[tokenId] = _allTokens.length;
        _allTokens.push(tokenId);
    }

    function _addTokenToOwnerEnumeration(address to, uint256 tokenId) internal {
        _ownedTokensIndex[tokenId] = _ownedTokens[to].length;
        _ownedTokens[to].push(tokenId);
    }

    function _removeTokenFromOwnerEnumeration(address from, uint256 tokenId) internal {
        uint256 lastTokenIndex = _ownedTokens[from].length - 1;
        uint256 tokenIndex = _ownedTokensIndex[tokenId];

        if (tokenIndex != lastTokenIndex) {
            uint256 lastTokenId = _ownedTokens[from][lastTokenIndex];
            _ownedTokens[from][tokenIndex] = lastTokenId;
            _ownedTokensIndex[lastTokenId] = tokenIndex;
        }

        _ownedTokens[from].pop();
        delete _ownedTokensIndex[tokenId];
    }
}