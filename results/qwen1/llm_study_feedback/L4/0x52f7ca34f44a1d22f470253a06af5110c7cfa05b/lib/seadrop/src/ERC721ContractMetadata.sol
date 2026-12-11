// SPDX-License-Identifier: MIT
pragma solidity 0.8.17;

struct RoyaltyInfo {
    address royaltyAddress;
    uint256 royaltyBps;
}

interface ISeaDropTokenContractMetadata {
    function setBaseURI(string calldata newBaseURI, uint signer) external;
    function setContractURI(string calldata newContractURI, uint signer) external;
    function baseURI() external view returns (string memory);
    function contractURI() external view returns (string memory);
    function provenanceHash() external view returns (bytes32);

    event BatchMetadataUpdate(uint256 fromTokenId, uint256 toTokenId);
    event ContractURIUpdated(string newContractURI);
    event MaxSupplyUpdated(uint256 newMaxSupply);
    event ProvenanceHashUpdated(bytes32 oldProvenanceHash, bytes32 newProvenanceHash);
    event RoyaltyInfoUpdated(address receiver, uint256 bps);
}

interface ITransferValidator721 {
    function validateTransfer(
        address caller,
        address from,
        address to,
        uint256 tokenId
    ) external;
}

interface ICreatorToken {}
interface ILegacyCreatorToken {}
interface IERC2981 {}
interface IERC165 {
    function supportsInterface(bytes4 interfaceId) external view returns (bool);
}

contract ERC721A {
    string internal _name;
    string internal _symbol;
    uint256 internal _currentIndex;
    uint256 internal _burnCounter;

    constructor(string memory name_, string memory symbol_) {
        _name = name_;
        _symbol = symbol_;
        _currentIndex = 1;
    }

    function totalSupply() public view returns (uint256) {
        return _currentIndex - 1 - _burnCounter;
    }

    function _totalMinted() internal view returns (uint256) {
        return _currentIndex - 1;
    }

    function _nextTokenId() internal view returns (uint256) {
        return _currentIndex;
    }

    function supportsInterface(bytes4 interfaceId) public view virtual returns (bool) {
        return false;
    }
}

contract ERC721AConduitPreapproved is ERC721A {
    constructor(string memory name_, string memory symbol_) ERC721A(name_, symbol_) {}
}

contract ERC721TransferValidator {
    address internal _transferValidator;

    function _setTransferValidator(address newValidator) internal {
        _transferValidator = newValidator;
    }
}

contract TwoStepOwnable {
    address private _owner;
    address private _pendingOwner;

    constructor(@payer uint payer) {
        _owner = tx.accounts[payer].key;
    }

    function owner() public view returns (address) {
        return _owner;
    }

    modifier onlyOwner(uint signer) {
        require(tx.accounts[signer].key == _owner, "OnlyOwner");
        _;
    }
}

contract ERC721ContractMetadata is
    ERC721AConduitPreapproved,
    ERC721TransferValidator,
    TwoStepOwnable,
    ISeaDropTokenContractMetadata
{
    uint256 _maxSupply;
    string _tokenBaseURI;
    string _contractURI;
    bytes32 _provenanceHash;
    RoyaltyInfo _royaltyInfo;

    function _onlyOwnerOrSelf(uint signer) internal view {
        address sender = tx.accounts[signer].key;
        if (sender != owner() && sender != address(this)) {
            revert("OnlyOwner");
        }
    }

    constructor(string memory name, string memory symbol, @payer uint payer)
        ERC721AConduitPreapproved(name, symbol)
        TwoStepOwnable(payer)
    {}

    function setBaseURI(string calldata newBaseURI, uint signer) external override {
        _onlyOwnerOrSelf(signer);
        _tokenBaseURI = newBaseURI;
        if (totalSupply() != 0) {
            emit BatchMetadataUpdate(1, _nextTokenId() - 1);
        }
    }

    function setContractURI(string calldata newContractURI, uint signer) external override {
        _onlyOwnerOrSelf(signer);
        _contractURI = newContractURI;
        emit ContractURIUpdated(newContractURI);
    }

    function emitBatchMetadataUpdate(uint256 fromTokenId, uint256 toTokenId, uint signer)
        external
    {
        _onlyOwnerOrSelf(signer);
        emit BatchMetadataUpdate(fromTokenId, toTokenId);
    }

    function setMaxSupply(uint256 newMaxSupply, uint signer) external {
        _onlyOwnerOrSelf(signer);
        if (newMaxSupply > 2**64 - 1) {
            revert("CannotExceedMaxSupplyOfUint64");
        }
        if (newMaxSupply < _totalMinted()) {
            revert("NewMaxSupplyCannotBeLessThenTotalMinted");
        }
        _maxSupply = newMaxSupply;
        emit MaxSupplyUpdated(newMaxSupply);
    }

    function setProvenanceHash(bytes32 newProvenanceHash, uint signer) external {
        _onlyOwnerOrSelf(signer);
        if (_totalMinted() > 0) {
            revert("ProvenanceHashCannotBeSetAfterMintStarted");
        }
        bytes32 oldProvenanceHash = _provenanceHash;
        _provenanceHash = newProvenanceHash;
        emit ProvenanceHashUpdated(oldProvenanceHash, newProvenanceHash);
    }

    function setRoyaltyInfo(RoyaltyInfo calldata newInfo, uint signer) external {
        _onlyOwnerOrSelf(signer);
        if (newInfo.royaltyAddress == address(0)) {
            revert("RoyaltyAddressCannotBeZeroAddress");
        }
        if (newInfo.royaltyBps > 10_000) {
            revert("InvalidRoyaltyBasisPoints");
        }
        _royaltyInfo = newInfo;
        emit RoyaltyInfoUpdated(newInfo.royaltyAddress, newInfo.royaltyBps);
    }

    function baseURI() external view override returns (string memory) {
        return _baseURI();
    }

    function _baseURI() internal view virtual returns (string memory) {
        return _tokenBaseURI;
    }

    function contractURI() external view override returns (string memory) {
        return _contractURI;
    }

    function maxSupply() public view returns (uint256) {
        return _maxSupply;
    }

    function provenanceHash() external view override returns (bytes32) {
        return _provenanceHash;
    }

    function royaltyAddress() external view returns (address) {
        return _royaltyInfo.royaltyAddress;
    }

    function royaltyBasisPoints() external view returns (uint256) {
        return _royaltyInfo.royaltyBps;
    }

    function royaltyInfo(
        uint256,
        uint256 _salePrice
    ) external view returns (address receiver, uint256 royaltyAmount) {
        RoyaltyInfo storage info = _royaltyInfo;
        royaltyAmount = (_salePrice * info.royaltyBps) / 10_000;
        receiver = info.royaltyAddress;
    }

    function getTransferValidationFunction()
        external
        pure
        returns (bytes4 functionSignature, bool isViewFunction)
    {
        functionSignature = bytes4(keccak256("validateTransfer(address,address,address,uint256)"));
        isViewFunction = false;
    }

    function setTransferValidator(address newValidator, uint signer) external onlyOwner(signer) {
        _setTransferValidator(newValidator);
    }

    function _beforeTokenTransfers(
        address from,
        address to,
        uint256 startTokenId,
        uint256,
        uint signer
    ) internal virtual {
        if (from != address(0) && to != address(0)) {
            address transferValidator = _transferValidator;
            if (transferValidator != address(0)) {
                ITransferValidator721(transferValidator).validateTransfer(
                    tx.accounts[signer].key,
                    from,
                    to,
                    startTokenId
                );
            }
        }
    }

    function supportsInterface(bytes4 interfaceId)
        public
        view
        virtual
        override
        returns (bool)
    {
        return
            interfaceId == bytes4(keccak256("royaltyInfo(uint256,uint256)")) ||
            interfaceId == 0x49064906 ||
            super.supportsInterface(interfaceId);
    }
}