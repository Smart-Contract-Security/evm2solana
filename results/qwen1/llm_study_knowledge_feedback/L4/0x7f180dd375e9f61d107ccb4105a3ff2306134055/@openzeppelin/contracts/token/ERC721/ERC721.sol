contract ERC721 {
    string private _name;
    string private _symbol;

    mapping(uint64 => address) private _owners;
    mapping(address => uint64) private _balances;
    mapping(uint64 => address) private _tokenApprovals;
    mapping(address => mapping(address => bool)) private _operatorApprovals;

    event Transfer(address from, address to, uint64 tokenId);
    event Approval(address owner, address approved, uint64 tokenId);
    event ApprovalForAll(address owner, address operator, bool approved);

    @payer(payer)
    constructor(string name_, string symbol_) {
        _name = name_;
        _symbol = symbol_;
    }

    function supportsInterface(bytes4 interfaceId) public view virtual returns (bool) {
        return false;
    }

    function balanceOf(address owner) public view virtual returns (uint64) {
        require(owner != address(0), "ERC721: zero address");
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

    function tokenURI(uint64 tokenId) public view virtual returns (string memory) {
        _requireOwned(tokenId);
        string memory baseURI = _baseURI();
        if (bytes(baseURI).length > 0) {
            return string.concat(baseURI, uintToString(tokenId));
        }
        return "";
    }

    function uintToString(uint64 value) internal pure returns (string memory) {
        if (value == 0) {
            return "0";
        }
        uint64 temp = value;
        uint64 numDigits = 0;
        while (temp != 0) {
            numDigits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(numDigits);
        while (value != 0) {
            numDigits -= 1;
            buffer[numDigits] = bytes1(uint8(48 + uint64(value % 10)));
            value /= 10;
        }
        return string(buffer);
    }

    function _baseURI() internal view virtual returns (string memory) {
        return "";
    }

    function approve(address to, uint64 tokenId) public virtual {
        _approve(to, tokenId, tx.accounts.dataAccount.key);
    }

    function getApproved(uint64 tokenId) public view virtual returns (address) {
        _requireOwned(tokenId);
        return _getApproved(tokenId);
    }

    function setApprovalForAll(address operator, bool approved) public virtual {
        _setApprovalForAll(tx.accounts.dataAccount.key, operator, approved);
    }

    function isApprovedForAll(address owner, address operator) public view virtual returns (bool) {
        return _operatorApprovals[owner][operator];
    }

    function transferFrom(address from, address to, uint64 tokenId) public virtual {
        require(to != address(0), "ERC721: zero address");
        address previousOwner = _update(to, tokenId, tx.accounts.dataAccount.key);
        require(previousOwner == from, "ERC721: incorrect owner");
    }

    function safeTransferFrom(address from, address to, uint64 tokenId) public {
        safeTransferFrom(from, to, tokenId, "");
    }

    function safeTransferFrom(address from, address to, uint64 tokenId, bytes memory data) public virtual {
        transferFrom(from, to, tokenId);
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
        unchecked {
            _balances[account] += value;
        }
    }

    function _update(address to, uint64 tokenId, address auth) internal virtual returns (address) {
        address from = _ownerOf(tokenId);

        if (auth != address(0)) {
            _checkAuthorized(from, auth, tokenId);
        }

        if (from != address(0)) {
            _approve(address(0), tokenId, address(0), false);
            unchecked {
                _balances[from] -= 1;
            }
        }

        if (to != address(0)) {
            unchecked {
                _balances[to] += 1;
            }
        }

        _owners[tokenId] = to;

        emit Transfer(from, to, tokenId);

        return from;
    }

    function _mint(address to, uint64 tokenId) internal {
        require(to != address(0), "ERC721: zero address");
        address previousOwner = _update(to, tokenId, address(0));
        require(previousOwner == address(0), "ERC721: already minted");
    }

    function _safeMint(address to, uint64 tokenId) internal {
        _safeMint(to, tokenId, "");
    }

    function _safeMint(address to, uint64 tokenId, bytes memory data) internal virtual {
        _mint(to, tokenId);
    }

    function _burn(uint64 tokenId) internal {
        address previousOwner = _update(address(0), tokenId, address(0));
        require(previousOwner != address(0), "ERC721: nonexistent token");
    }

    function _transfer(address from, address to, uint64 tokenId) internal {
        require(to != address(0), "ERC721: zero address");
        address previousOwner = _update(to, tokenId, address(0));
        require(previousOwner != address(0), "ERC721: nonexistent token");
        require(previousOwner == from, "ERC721: incorrect owner");
    }

    function _safeTransfer(address from, address to, uint64 tokenId) internal {
        _safeTransfer(from, to, tokenId, "");
    }

    function _safeTransfer(address from, address to, uint64 tokenId, bytes memory data) internal virtual {
        _transfer(from, to, tokenId);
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
        require(owner != address(0), "ERC721: invalid approver");
        require(operator != address(0), "ERC721: invalid operator");
        _operatorApprovals[owner][operator] = approved;
        emit ApprovalForAll(owner, operator, approved);
    }

    function _requireOwned(uint64 tokenId) internal view returns (address) {
        address owner = _ownerOf(tokenId);
        require(owner != address(0), "ERC721: nonexistent token");
        return owner;
    }
}