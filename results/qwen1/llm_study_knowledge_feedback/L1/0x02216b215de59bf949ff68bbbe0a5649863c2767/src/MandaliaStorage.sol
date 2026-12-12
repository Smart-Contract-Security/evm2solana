contract MandaliaStorage {

    address public nft;

    mapping(uint64 => bytes32) private _seeds;
    mapping(uint64 => uint16)  private _txCounts;

    @mutableSigner(payer)
    function init(address nft_) external {
        require(nft == address(0));
        nft = nft_;
    }

    modifier onlyNFT() {
        require(tx.accounts.dataAccount.key == nft);
        _;
    }

    function setSeed(uint64 tokenId, bytes32 seed) external onlyNFT {
        _seeds[tokenId] = seed;
    }

    function incrementTransferCount(uint64 tokenId) external onlyNFT {
        unchecked { _txCounts[tokenId]++; }
    }

    function seedOf(uint64 tokenId) external view returns (bytes32) {
        return _seeds[tokenId];
    }

    function transferCountOf(uint64 tokenId) external view returns (uint16) {
        return _txCounts[tokenId];
    }
}