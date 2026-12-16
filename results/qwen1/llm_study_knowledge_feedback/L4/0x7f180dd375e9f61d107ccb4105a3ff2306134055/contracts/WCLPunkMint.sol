contract WCLPunkMint {
    uint64 private _nextTokenId;
    uint64 public mintPrice = 150000;
    uint64 public maxSupply = 3200;
    mapping(address => uint64) public mintedPerWallet;
    uint64 public maxPerWallet = 3;

    string public name;
    string public symbol;
    address public owner;

    mapping(uint64 => address) private _owners;
    mapping(uint64 => string) private _tokenURIs;
    mapping(address => uint64) private _balances;
    uint64[] private _allTokens;
    mapping(uint64 => uint64) private _allTokensIndex;
    mapping(address => mapping(uint64 => uint64)) private _ownedTokens;
    mapping(uint64 => uint64) private _ownedTokensIndex;

    event Transfer(address from, address to, uint64 tokenId);
    event Mint(address to, uint64 tokenId, string uri);

    @payer(payer)
    @space(8192)
    constructor(@mutableSigner payer address) {
        name = "WCL Punk Mint";
        symbol = "PUNK";
        owner = payer;
    }

    modifier onlyOwner() {
        require(tx.accounts.payer.key == owner);
        _;
    }

    @mutableSigner(payer)
    function mint(string memory uri) external {
        address payer = tx.accounts.payer.key;
        require(_nextTokenId < maxSupply);
        require(mintedPerWallet[payer] < maxPerWallet);

        uint64 tokenId = _nextTokenId++;
        _owners[tokenId] = payer;
        _balances[payer]++;
        _tokenURIs[tokenId] = uri;
        mintedPerWallet[payer]++;

        _allTokensIndex[tokenId] = uint64(_allTokens.length);
        _allTokens.push(tokenId);

        emit Transfer(address(0), payer, tokenId);
        emit Mint(payer, tokenId, uri);
    }

    function totalMinted() external view returns (uint64) {
        return _nextTokenId;
    }

    @mutableSigner(payer)
    function withdraw() external onlyOwner {
    }

    function tokenURI(uint64 tokenId) public view returns (string memory) {
        require(_owners[tokenId] != address(0));
        return _tokenURIs[tokenId];
    }

    function balanceOf(address account) public view returns (uint64) {
        require(account != address(0));
        return _balances[account];
    }

    function ownerOf(uint64 tokenId) public view returns (address) {
        address tokenOwner = _owners[tokenId];
        require(tokenOwner != address(0));
        return tokenOwner;
    }

    function totalSupply() public view returns (uint64) {
        return uint64(_allTokens.length);
    }

    function supportsInterface(bytes4 interfaceId) public pure returns (bool) {
        return false;
    }
}