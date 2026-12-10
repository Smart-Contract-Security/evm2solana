// SPDX-License-Identifier: MIT
pragma solidity ^0.8.17;

struct RoyaltyInfo {
    address royaltyAddress;
    uint256 royaltyBps;
}

error OnlyOwner();
error CannotExceedMaxSupplyOfUint64(uint256 newMaxSupply);
error NewMaxSupplyCannotBeLessThenTotalMinted(uint256 newMaxSupply, uint256 totalMinted);
error ProvenanceHashCannotBeSetAfterMintStarted();
error RoyaltyAddressCannotBeZeroAddress();
error InvalidRoyaltyBasisPoints(uint256 bps);

event BatchMetadataUpdate(uint256 fromTokenId, uint256 toTokenId);
event ContractURIUpdated(string newContractURI);
event MaxSupplyUpdated(uint256 newMaxSupply);
event ProvenanceHashUpdated(bytes32 oldProvenanceHash, bytes32 newProvenanceHash);
event RoyaltyInfoUpdated(address royaltyAddress, uint256 royaltyBps);
event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
event TransferValidatorUpdated(address oldValidator, address newValidator);
event Transfer(address indexed from, address indexed to, uint256 indexed tokenId);
event Approval(address indexed owner, address indexed approved, uint256 indexed tokenId);
event ApprovalForAll(address indexed owner, address indexed operator, bool approved);

interface ITransferValidator721 {
    function validateTransfer(
        address caller,
        address from,
        address to,
        uint256 tokenId
    ) external;
}

contract ERC721ContractMetadata {
    string private _name;
    string private _symbol;

    address public _owner;
    address public _pendingOwner;

    mapping(uint256 => address) private _owners;
    mapping(address => uint256) private _balances;
    mapping(uint256 => address) private _tokenApprovals;
    mapping(address => mapping(address => bool)) private _operatorApprovals;

    uint256 private _currentIndex;
    uint256 private _burnCounter;

    address internal _transferValidator;

    uint256 _maxSupply;
    string _tokenBaseURI;
    string _contractURI;
    bytes32 _provenanceHash;
    RoyaltyInfo _royaltyInfo;

    constructor(string memory name_, string memory symbol_) {
        _name = name_;
        _symbol = symbol_;
        _owner = msg.sender;
        _currentIndex = 1;
        emit OwnershipTransferred(address(0), msg.sender);
    }

    modifier onlyOwner() {
        require(msg.sender == _owner, "Not owner");
        _;
    }

    function _onlyOwnerOrSelf() internal view {
        if (msg.sender != _owner && msg.sender != address(this)) {
            revert OnlyOwner();
        }
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function transferOwnership(address newOwner) external onlyOwner {
        _pendingOwner = newOwner;
    }

    function acceptOwnership() external {
        require(msg.sender == _pendingOwner, "Not pending owner");
        emit OwnershipTransferred(_owner, msg.sender);
        _owner = msg.sender;
        _pendingOwner = address(0);
    }

    function name() public view returns (string memory) {
        return _name;
    }

    function symbol() public view returns (string memory) {
        return _symbol;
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

    function balanceOf(address owner_) public view returns (uint256) {
        require(owner_ != address(0), "Zero address");
        return _balances[owner_];
    }

    function ownerOf(uint256 tokenId) public view returns (address) {
        address tokenOwner = _owners[tokenId];
        require(tokenOwner != address(0), "Not minted or burned");
        return tokenOwner;
    }

    function approve(address to, uint256 tokenId) public {
        address tokenOwner = ownerOf(tokenId);
        require(to != tokenOwner, "Approval to owner");
        require(
            msg.sender == tokenOwner || isApprovedForAll(tokenOwner, msg.sender),
            "Not authorized"
        );
        _tokenApprovals[tokenId] = to;
        emit Approval(tokenOwner, to, tokenId);
    }

    function getApproved(uint256 tokenId) public view returns (address) {
        require(_owners[tokenId] != address(0), "Not minted");
        return _tokenApprovals[tokenId];
    }

    function setApprovalForAll(address operator, bool approved) public {
        require(operator != msg.sender, "Approve to caller");
        _operatorApprovals[msg.sender][operator] = approved;
        emit ApprovalForAll(msg.sender, operator, approved);
    }

    function isApprovedForAll(address owner_, address operator) public view returns (bool) {
        return _operatorApprovals[owner_][operator];
    }

    function transferFrom(address from, address to, uint256 tokenId) public {
        require(_isApprovedOrOwner(msg.sender, tokenId), "Not authorized");
        _transfer(from, to, tokenId);
    }

    function safeTransferFrom(address from, address to, uint256 tokenId) public {
        transferFrom(from, to, tokenId);
    }

    function safeTransferFrom(address from, address to, uint256 tokenId, bytes memory) public {
        transferFrom(from, to, tokenId);
    }

    function _isApprovedOrOwner(address spender, uint256 tokenId) internal view returns (bool) {
        address tokenOwner = ownerOf(tokenId);
        return (spender == tokenOwner ||
            getApproved(tokenId) == spender ||
            isApprovedForAll(tokenOwner, spender));
    }

    function _mint(address to, uint256 quantity) internal {
        require(to != address(0), "Mint to zero address");
        uint256 startTokenId = _currentIndex;
        for (uint256 i = 0; i < quantity; i++) {
            _owners[startTokenId + i] = to;
            emit Transfer(address(0), to, startTokenId + i);
        }
        _balances[to] += quantity;
        _currentIndex += quantity;
    }

    function _transfer(address from, address to, uint256 tokenId) internal {
        require(ownerOf(tokenId) == from, "Wrong owner");
        require(to != address(0), "Transfer to zero");

        _beforeTokenTransfers(from, to, tokenId, 1);

        delete _tokenApprovals[tokenId];
        _balances[from] -= 1;
        _balances[to] += 1;
        _owners[tokenId] = to;

        emit Transfer(from, to, tokenId);
    }

    function setBaseURI(string calldata newBaseURI) external {
        _onlyOwnerOrSelf();
        _tokenBaseURI = newBaseURI;
        if (totalSupply() != 0) {
            emit BatchMetadataUpdate(1, _nextTokenId() - 1);
        }
    }

    function setContractURI(string calldata newContractURI) external {
        _onlyOwnerOrSelf();
        _contractURI = newContractURI;
        emit ContractURIUpdated(newContractURI);
    }

    function emitBatchMetadataUpdate(uint256 fromTokenId, uint256 toTokenId) external {
        _onlyOwnerOrSelf();
        emit BatchMetadataUpdate(fromTokenId, toTokenId);
    }

    function setMaxSupply(uint256 newMaxSupply) external {
        _onlyOwnerOrSelf();
        if (newMaxSupply > type(uint64).max) {
            revert CannotExceedMaxSupplyOfUint64(newMaxSupply);
        }
        if (newMaxSupply < _totalMinted()) {
            revert NewMaxSupplyCannotBeLessThenTotalMinted(newMaxSupply, _totalMinted());
        }
        _maxSupply = newMaxSupply;
        emit MaxSupplyUpdated(newMaxSupply);
    }

    function setProvenanceHash(bytes32 newProvenanceHash) external {
        _onlyOwnerOrSelf();
        if (_totalMinted() > 0) {
            revert ProvenanceHashCannotBeSetAfterMintStarted();
        }
        bytes32 oldProvenanceHash = _provenanceHash;
        _provenanceHash = newProvenanceHash;
        emit ProvenanceHashUpdated(oldProvenanceHash, newProvenanceHash);
    }

    function setRoyaltyInfo(RoyaltyInfo calldata newInfo) external {
        _onlyOwnerOrSelf();
        if (newInfo.royaltyAddress == address(0)) {
            revert RoyaltyAddressCannotBeZeroAddress();
        }
        if (newInfo.royaltyBps > 10_000) {
            revert InvalidRoyaltyBasisPoints(newInfo.royaltyBps);
        }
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

    function maxSupply() public view returns (uint256) {
        return _maxSupply;
    }

    function provenanceHash() external view returns (bytes32) {
        return _provenanceHash;
    }

    function royaltyAddress() external view returns (address) {
        return _royaltyInfo.royaltyAddress;
    }

    function royaltyBasisPoints() external view returns (uint256) {
        return _royaltyInfo.royaltyBps;
    }

    function royaltyInfo(uint256, uint256 _salePrice)
        external
        view
        returns (address receiver, uint256 royaltyAmount)
    {
        RoyaltyInfo storage info = _royaltyInfo;
        royaltyAmount = (_salePrice * info.royaltyBps) / 10_000;
        receiver = info.royaltyAddress;
    }

    function getTransferValidationFunction()
        external
        pure
        returns (bytes4 functionSignature, bool isViewFunction)
    {
        functionSignature = ITransferValidator721.validateTransfer.selector;
        isViewFunction = false;
    }

    function setTransferValidator(address newValidator) external onlyOwner {
        _setTransferValidator(newValidator);
    }

    function _setTransferValidator(address newValidator) internal {
        emit TransferValidatorUpdated(_transferValidator, newValidator);
        _transferValidator = newValidator;
    }

    function _beforeTokenTransfers(
        address from,
        address to,
        uint256 startTokenId,
        uint256
    ) internal virtual {
        if (from != address(0) && to != address(0)) {
            address transferValidatorAddr = _transferValidator;
            if (transferValidatorAddr != address(0)) {
                ITransferValidator721(transferValidatorAddr).validateTransfer(
                    msg.sender,
                    from,
                    to,
                    startTokenId
                );
            }
        }
    }

    function supportsInterface(bytes4 interfaceId) public view virtual returns (bool) {
        return
            interfaceId == 0x01ffc9a7 || // ERC165
            interfaceId == 0x80ac58cd || // ERC721
            interfaceId == 0x5b5e139f || // ERC721Metadata
            interfaceId == 0x2a55205a || // ERC2981
            interfaceId == 0x49064906;   // ERC4906
    }
}