// SPDX-License-Identifier: MIT
pragma solidity 0.8.17;

@program_id("ERc721AConduitPreapproved11111111111111111")
abstract contract ERC721AConduitPreapproved {
    address internal constant _CONDUIT =
        address"1E0049783F008A0085193E00003D00cd54003c76";

    string private _name;
    string private _symbol;

    mapping(uint256 => address) private _owners;
    mapping(address => uint256) private _balances;
    mapping(uint256 => address) private _tokenApprovals;
    mapping(address => mapping(address => bool)) private _operatorApprovals;

    uint256 private _currentIndex;
    uint256 private _burnedCounter;

    constructor(
        string memory name_,
        string memory symbol_
    ) {
        _name = name_;
        _symbol = symbol_;
        _currentIndex = 0;
        _burnedCounter = 0;
    }

    function name() public view virtual returns (string memory) {
        return _name;
    }

    function symbol() public view virtual returns (string memory) {
        return _symbol;
    }

    function totalSupply() public view virtual returns (uint256) {
        return _currentIndex - _burnedCounter;
    }

    function balanceOf(address owner) public view virtual returns (uint256) {
        require(owner != address(0));
        return _balances[owner];
    }

    function ownerOf(uint256 tokenId) public view virtual returns (address) {
        require(_exists(tokenId));
        return _owners[tokenId];
    }

    function approve(address to, uint256 tokenId, address msgSender) public virtual {
        address owner = ownerOf(tokenId);
        require(to != owner);
        require(
            msgSender == owner || isApprovedForAll(owner, msgSender)
        );
        _tokenApprovals[tokenId] = to;
    }

    function getApproved(uint256 tokenId) public view virtual returns (address) {
        require(_exists(tokenId));
        return _tokenApprovals[tokenId];
    }

    function setApprovalForAll(address operator, bool approved, address msgSender) public virtual {
        require(operator != msgSender);
        _operatorApprovals[msgSender][operator] = approved;
    }

    function isApprovedForAll(
        address owner,
        address operator
    ) public view virtual returns (bool) {
        if (operator == _CONDUIT) {
            return true;
        }
        return _operatorApprovals[owner][operator];
    }

    function transferFrom(address from, address to, uint256 tokenId, address msgSender) public virtual {
        require(_isApprovedOrOwner(msgSender, tokenId));
        _transfer(from, to, tokenId);
    }

    function safeTransferFrom(address from, address to, uint256 tokenId, address msgSender) public virtual {
        transferFrom(from, to, tokenId, msgSender);
    }

    function safeTransferFrom(address from, address to, uint256 tokenId, bytes memory data, address msgSender) public virtual {
        transferFrom(from, to, tokenId, msgSender);
    }

    function _exists(uint256 tokenId) internal view virtual returns (bool) {
        return tokenId < _currentIndex && _owners[tokenId] != address(0);
    }

    function _isApprovedOrOwner(address spender, uint256 tokenId) internal view virtual returns (bool) {
        address owner = ownerOf(tokenId);
        return (spender == owner ||
            getApproved(tokenId) == spender ||
            isApprovedForAll(owner, spender));
    }

    function _mint(address to, uint256 quantity) internal virtual {
        require(to != address(0));
        require(quantity > 0);

        uint256 startTokenId = _currentIndex;
        _balances[to] += quantity;

        for (uint256 i = 0; i < quantity; i++) {
            _owners[startTokenId + i] = to;
        }

        _currentIndex += quantity;
    }

    function _burn(uint256 tokenId) internal virtual {
        address owner = ownerOf(tokenId);
        _balances[owner] -= 1;
        delete _owners[tokenId];
        delete _tokenApprovals[tokenId];
        _burnedCounter += 1;
    }

    function _transfer(address from, address to, uint256 tokenId) internal virtual {
        require(ownerOf(tokenId) == from);
        require(to != address(0));

        delete _tokenApprovals[tokenId];
        _balances[from] -= 1;
        _balances[to] += 1;
        _owners[tokenId] = to;
    }
}