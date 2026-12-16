// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

@program_id("WCLPunkMint11111111111111111111111111111111")
contract WCLPunkMint {
    @payer(payer)
    @account(stateAccount)
    constructor() {
        stateAccount._name = "WCL Punk Mint";
        stateAccount._symbol = "PUNK";
        stateAccount._owner = tx.accounts.payer.key;
    }

    @account(stateAccount)
    function name() public view returns (string memory) {
        return stateAccount._name;
    }

    @account(stateAccount)
    function symbol() public view returns (string memory) {
        return stateAccount._symbol;
    }

    @account(stateAccount)
    function owner() public view returns (address) {
        return stateAccount._owner;
    }

    @account(stateAccount)
    function balanceOf(address account) public view returns (uint256) {
        require(account != address(0));
        return stateAccount._balances[account];
    }

    @account(stateAccount)
    function ownerOf(uint256 tokenId) public view returns (address) {
        address tokenOwner = stateAccount._owners[tokenId];
        require(tokenOwner != address(0));
        return tokenOwner;
    }

    @account(stateAccount)
    function totalSupply() public view returns (uint256) {
        return stateAccount._allTokens.length;
    }

    @account(stateAccount)
    function tokenByIndex(uint256 index) public view returns (uint256) {
        require(index < stateAccount._allTokens.length);
        return stateAccount._allTokens[index];
    }

    @account(stateAccount)
    function tokenOfOwnerByIndex(address account, uint256 index) public view returns (uint256) {
        require(index < stateAccount._balances[account]);
        return stateAccount._ownedTokens[account][index];
    }

    @account(stateAccount)
    function approve(address to, uint256 tokenId) public {
        address tokenOwner = ownerOf(tokenId);
        require(to != tokenOwner);
        require(tx.accounts.payer.key == tokenOwner || isApprovedForAll(tokenOwner, tx.accounts.payer.key));
        stateAccount._tokenApprovals[tokenId] = to;
        emit Approval(tokenOwner, to, tokenId);
    }

    @account(stateAccount)
    function getApproved(uint256 tokenId) public view returns (address) {
        require(stateAccount._owners[tokenId] != address(0));
        return stateAccount._tokenApprovals[tokenId];
    }

    @account(stateAccount)
    function setApprovalForAll(address operator, bool approved) public {
        require(operator != tx.accounts.payer.key);
        stateAccount._operatorApprovals[tx.accounts.payer.key][operator] = approved;
        emit ApprovalForAll(tx.accounts.payer.key, operator, approved);
    }

    @account(stateAccount)
    function isApprovedForAll(address account, address operator) public view returns (bool) {
        return stateAccount._operatorApprovals[account][operator];
    }

    @account(stateAccount)
    function transferFrom(address from, address to, uint256 tokenId) public {
        require(_isApprovedOrOwner(tx.accounts.payer.key, tokenId));
        _transfer(from, to, tokenId);
    }

    @account(stateAccount)
    function safeTransferFrom(address from, address to, uint256 tokenId) public {
        transferFrom(from, to, tokenId);
    }

    @account(stateAccount)
    function safeTransferFrom(address from, address to, uint256 tokenId, bytes memory) public {
        transferFrom(from, to, tokenId);
    }

    function supportsInterface(bytes4 interfaceId) public pure returns (bool) {
        return interfaceId == 0x80ac58cd || interfaceId == 0x5b5e139f || interfaceId == 0x780e9d63 || interfaceId == 0x01ffc9a7;
    }

    @account(stateAccount)
    function _isApprovedOrOwner(address spender, uint256 tokenId) internal view returns (bool) {
        address tokenOwner = ownerOf(tokenId);
        return (spender == tokenOwner || getApproved(tokenId) == spender || isApprovedForAll(tokenOwner, spender));
    }

    @account(stateAccount)
    function _safeMint(address to, uint256 tokenId) internal {
        _mint(to, tokenId);
    }

    @account(stateAccount)
    function _mint(address to, uint256 tokenId) internal {
        require(to != address(0));
        require(stateAccount._owners[tokenId] == address(0));
        _addTokenToOwnerEnumeration(to, tokenId);
        _addTokenToAllTokensEnumeration(tokenId);
        stateAccount._balances[to] += 1;
        stateAccount._owners[tokenId] = to;
        emit Transfer(address(0), to, tokenId);
    }

    @account(stateAccount)
    function _setTokenURI(uint256 tokenId, string memory uri) internal {
        require(stateAccount._owners[tokenId] != address(0));
        stateAccount._tokenURIs[tokenId] = uri;
    }

    @account(stateAccount)
    function tokenURI(uint256 tokenId) public view returns (string memory) {
        require(stateAccount._owners[tokenId] != address(0));
        return stateAccount._tokenURIs[tokenId];
    }

    @account(stateAccount)
    function _transfer(address from, address to, uint256 tokenId) internal {
        require(ownerOf(tokenId) == from);
        require(to != address(0));
        delete stateAccount._tokenApprovals[tokenId];
        _removeTokenFromOwnerEnumeration(from, tokenId);
        stateAccount._balances[from] -= 1;
        _addTokenToOwnerEnumeration(to, tokenId);
        stateAccount._balances[to] += 1;
        stateAccount._owners[tokenId] = to;
        emit Transfer(from, to, tokenId);
    }

    @account(stateAccount)
    function _addTokenToOwnerEnumeration(address to, uint256 tokenId) private {
        uint256 length = stateAccount._balances[to];
        stateAccount._ownedTokens[to][length] = tokenId;
        stateAccount._ownedTokensIndex[tokenId] = length;
    }

    @account(stateAccount)
    function _addTokenToAllTokensEnumeration(uint256 tokenId) private {
        stateAccount._allTokensIndex[tokenId] = stateAccount._allTokens.length;
        stateAccount._allTokens.push(tokenId);
    }

    @account(stateAccount)
    function _removeTokenFromOwnerEnumeration(address from, uint256 tokenId) private {
        uint256 lastTokenIndex = stateAccount._balances[from] - 1;
        uint256 tokenIndex = stateAccount._ownedTokensIndex[tokenId];
        if (tokenIndex != lastTokenIndex) {
            uint256 lastTokenId = stateAccount._ownedTokens[from][lastTokenIndex];
            stateAccount._ownedTokens[from][tokenIndex] = lastTokenId;
            stateAccount._ownedTokensIndex[lastTokenId] = tokenIndex;
        }
        delete stateAccount._ownedTokensIndex[tokenId];
        delete stateAccount._ownedTokens[from][lastTokenIndex];
    }

    @account(stateAccount)
    function mint(string memory uri) external {
        require(tx.accounts.payer.lamports >= stateAccount.mintPrice);
        require(stateAccount._nextTokenId < stateAccount.maxSupply);
        require(stateAccount.mintedPerWallet[tx.accounts.payer.key] < stateAccount.maxPerWallet);

        uint256 tokenId = stateAccount._nextTokenId++;
        _safeMint(tx.accounts.payer.key, tokenId);
        _setTokenURI(tokenId, uri);
        stateAccount.mintedPerWallet[tx.accounts.payer.key]++;
    }

    @account(stateAccount)
    function totalMinted() external view returns (uint256) {
        return stateAccount._nextTokenId;
    }

    @account(stateAccount)
    function withdraw() external {
        require(tx.accounts.payer.key == stateAccount._owner);
    }
}

@program_id("StateAcct11111111111111111111111111111111111")
contract StateAccount {
    uint256 _nextTokenId;
    uint256 mintPrice = 150000000000000;
    uint256 maxSupply = 3200;
    mapping(address => uint256) mintedPerWallet;
    uint256 maxPerWallet = 3;

    string _name;
    string _symbol;
    address _owner;
    mapping(uint256 => address) _owners;
    mapping(address => uint256) _balances;
    mapping(uint256 => address) _tokenApprovals;
    mapping(address => mapping(address => bool)) _operatorApprovals;
    mapping(uint256 => string) _tokenURIs;
    uint256[] _allTokens;
    mapping(uint256 => uint256) _allTokensIndex;
    mapping(address => mapping(uint256 => uint256)) _ownedTokens;
    mapping(uint256 => uint256) _ownedTokensIndex;

    @payer(payer)
    constructor() {}
}