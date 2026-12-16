contract ERC721ContractMetadata {
    struct RoyaltyInfo {
        address royaltyAddress;
        uint64 royaltyBps;
    }

    event BatchMetadataUpdate(uint64 fromTokenId, uint64 toTokenId);
    event ContractURIUpdated(string newContractURI);
    event MaxSupplyUpdated(uint64 newMaxSupply);
    event ProvenanceHashUpdated(bytes32 oldProvenanceHash, bytes32 newProvenanceHash);
    event RoyaltyInfoUpdated(address royaltyAddress, uint64 royaltyBps);

    uint64 _maxSupply;
    string _tokenBaseURI;
    string _contractURI;
    bytes32 _provenanceHash;
    RoyaltyInfo _royaltyInfo;
    address _owner;
    address _transferValidator;
    uint64 _totalMintedCount;

    constructor(string memory name, string memory symbol) {
        _owner = tx.accounts[0].key;
    }

    function _onlyOwnerOrSelf() internal view {
        address caller = tx.accounts[0].key;
        require(caller == _owner || caller == tx.accounts.dataAccount.key, "not owner");
    }

    function setBaseURI(string memory newBaseURI) external {
        _onlyOwnerOrSelf();
        _tokenBaseURI = newBaseURI;
        if (_totalMintedCount != 0) {
            emit BatchMetadataUpdate(1, _totalMintedCount - 1);
        }
    }

    function setContractURI(string memory newContractURI) external {
        _onlyOwnerOrSelf();
        _contractURI = newContractURI;
        emit ContractURIUpdated(newContractURI);
    }

    function emitBatchMetadataUpdate(uint64 fromTokenId, uint64 toTokenId) external {
        _onlyOwnerOrSelf();
        emit BatchMetadataUpdate(fromTokenId, toTokenId);
    }

    function setMaxSupply(uint64 newMaxSupply) external {
        _onlyOwnerOrSelf();
        require(newMaxSupply >= _totalMintedCount, "supply too low");
        _maxSupply = newMaxSupply;
        emit MaxSupplyUpdated(newMaxSupply);
    }

    function setProvenanceHash(bytes32 newProvenanceHash) external {
        _onlyOwnerOrSelf();
        require(_totalMintedCount == 0, "mint started");
        bytes32 oldProvenanceHash = _provenanceHash;
        _provenanceHash = newProvenanceHash;
        emit ProvenanceHashUpdated(oldProvenanceHash, newProvenanceHash);
    }

    function setRoyaltyInfo(RoyaltyInfo memory newInfo) external {
        _onlyOwnerOrSelf();
        require(newInfo.royaltyAddress != address(0), "zero address");
        require(newInfo.royaltyBps <= 10_000, "invalid bps");
        _royaltyInfo = newInfo;
        emit RoyaltyInfoUpdated(newInfo.royaltyAddress, newInfo.royaltyBps);
    }

    function baseURI() external view returns (string memory) {
        return _baseURI();
    }

    function _baseURI() internal view virtual returns (string memory) {
        return _tokenBaseURI;
    }

    function contractURI() external view returns (string memory) {
        return _contractURI;
    }

    function maxSupply() public view returns (uint64) {
        return _maxSupply;
    }

    function provenanceHash() external view returns (bytes32) {
        return _provenanceHash;
    }

    function royaltyAddress() external view returns (address) {
        return _royaltyInfo.royaltyAddress;
    }

    function royaltyBasisPoints() external view returns (uint64) {
        return _royaltyInfo.royaltyBps;
    }

    function royaltyInfo(uint64, uint64 _salePrice) external view returns (address receiver, uint64 royaltyAmount) {
        RoyaltyInfo storage info = _royaltyInfo;
        royaltyAmount = uint64((uint128(_salePrice) * uint128(info.royaltyBps)) / 10_000);
        receiver = info.royaltyAddress;
    }

    function getTransferValidationFunction() external pure returns (bytes8 functionSignature, bool isViewFunction) {
        bytes32 hash = sha256("global:validateTransfer");
        bytes8 sig;
        for (uint64 i = 0; i < 8; i++) {
            sig |= bytes8(uint64(uint8(hash[i])) << (i * 8));
        }
        functionSignature = sig;
        isViewFunction = false;
    }

    function setTransferValidator(address newValidator) external {
        require(tx.accounts[0].key == _owner, "not owner");
        _transferValidator = newValidator;
    }

    function supportsInterface(bytes4 interfaceId) public view virtual returns (bool) {
        return interfaceId == 0x49064906;
    }
}