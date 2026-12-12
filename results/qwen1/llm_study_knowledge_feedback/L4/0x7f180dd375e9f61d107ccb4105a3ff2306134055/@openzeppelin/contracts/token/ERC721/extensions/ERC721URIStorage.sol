abstract contract IERC165 {
    function supportsInterface(bytes4 interfaceId) public view virtual returns (bool);
}

interface IERC4906 {
    event MetadataUpdate(uint64 _tokenId);
    event BatchMetadataUpdate(uint64 _fromTokenId, uint64 _toTokenId);
}

abstract contract ERC721 is IERC165 {
    mapping(uint64 => address) internal _owners;
    mapping(address => uint64) internal _balances;

    function _requireOwned(uint64 tokenId) internal view {
        require(_owners[tokenId] != address(0));
    }

    function _baseURI() internal view virtual returns (string memory) {
        return "";
    }

    function tokenURI(uint64 tokenId) public view virtual returns (string memory) {
        _requireOwned(tokenId);
        string memory base = _baseURI();
        if (bytes(base).length == 0) {
            return "";
        }
        return base;
    }

    function supportsInterface(bytes4 interfaceId) public view virtual override returns (bool) {
        return false;
    }
}

abstract contract ERC721URIStorage is IERC4906, ERC721 {
    bytes4 private constant ERC4906_INTERFACE_ID = bytes4(0x49064906);

    mapping(uint64 => string) private _tokenURIs;

    function supportsInterface(bytes4 interfaceId) public view virtual override(ERC721, IERC165) returns (bool) {
        return interfaceId == ERC4906_INTERFACE_ID || super.supportsInterface(interfaceId);
    }

    function tokenURI(uint64 tokenId) public view virtual override returns (string memory) {
        _requireOwned(tokenId);

        string memory base = _baseURI();
        string memory suffix = _suffixURI(tokenId);

        if (bytes(base).length == 0) {
            return suffix;
        }
        if (bytes(suffix).length > 0) {
            return string.concat(base, suffix);
        }

        return super.tokenURI(tokenId);
    }

    function _setTokenURI(uint64 tokenId, string memory _tokenURI) internal virtual {
        _tokenURIs[tokenId] = _tokenURI;
        emit MetadataUpdate(tokenId);
    }

    function _suffixURI(uint64 tokenId) internal view virtual returns (string memory) {
        return _tokenURIs[tokenId];
    }
}