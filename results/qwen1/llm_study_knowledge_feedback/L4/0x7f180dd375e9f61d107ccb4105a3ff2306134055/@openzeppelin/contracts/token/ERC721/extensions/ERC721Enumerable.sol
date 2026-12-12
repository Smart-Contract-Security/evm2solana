abstract contract IERC165 {
    function supportsInterface(bytes4 interfaceId) public view virtual returns (bool);
}

abstract contract ERC721 is IERC165 {
    mapping(address => uint64) private _balances;
    mapping(uint64 => address) private _owners;

    function balanceOf(address owner) public view virtual returns (uint64) {
        return _balances[owner];
    }

    function ownerOf(uint64 tokenId) public view virtual returns (address) {
        return _owners[tokenId];
    }

    function supportsInterface(bytes4 interfaceId) public view virtual override returns (bool) {
        return false;
    }

    function _update(address to, uint64 tokenId, address auth) internal virtual returns (address) {
        address previousOwner = _owners[tokenId];
        if (previousOwner != address(0)) {
            _balances[previousOwner] -= 1;
        }
        _owners[tokenId] = to;
        if (to != address(0)) {
            _balances[to] += 1;
        }
        return previousOwner;
    }

    function _increaseBalance(address account, uint64 amount) internal virtual {
        _balances[account] += amount;
    }
}

abstract contract IERC721Enumerable is IERC165 {
    function tokenOfOwnerByIndex(address owner, uint64 index) public view virtual returns (uint64);
    function totalSupply() public view virtual returns (uint64);
    function tokenByIndex(uint64 index) public view virtual returns (uint64);
}

abstract contract ERC721Enumerable is ERC721, IERC721Enumerable {
    mapping(address => mapping(uint64 => uint64)) private _ownedTokens;
    mapping(uint64 => uint64) private _ownedTokensIndex;

    uint64[] private _allTokens;
    mapping(uint64 => uint64) private _allTokensIndex;

    function supportsInterface(bytes4 interfaceId) public view virtual override(IERC165, ERC721) returns (bool) {
        return super.supportsInterface(interfaceId);
    }

    function tokenOfOwnerByIndex(address owner, uint64 index) public view virtual override returns (uint64) {
        require(index < balanceOf(owner));
        return _ownedTokens[owner][index];
    }

    function totalSupply() public view virtual override returns (uint64) {
        return uint64(_allTokens.length);
    }

    function tokenByIndex(uint64 index) public view virtual override returns (uint64) {
        require(index < totalSupply());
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
        require(amount == 0);
        super._increaseBalance(account, amount);
    }
}