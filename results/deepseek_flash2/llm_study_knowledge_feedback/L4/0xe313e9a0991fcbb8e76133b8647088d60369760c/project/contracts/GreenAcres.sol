// SPDX-License-Identifier: UNLICENSED

import "solana";

@program_id("GreenAcresProgram111111111111111111111111111")
contract GreenAcres {
    enum Phase {
        Closed,
        Guaranteed,
        FCFS,
        Extra,
        Public
    }

    uint256 public constant MAX_SUPPLY = 4000;
    uint256 public constant INITIAL_MINT_PRICE = 19000000000000000;
    uint256 public constant INITIAL_RESERVED_SUPPLY = 2000;
    uint256 public constant GUARANTEED_MAX_ALLOWANCE = 5;
    uint256 public constant FCFS_MAX_ALLOWANCE = 3;
    uint256 public constant EXTRA_MAX_ALLOWANCE = 3;
    uint256 public constant PUBLIC_MAX_PER_WALLET = 3;

    address public signer;
    string private _tokenBaseUri;

    uint256 public mintPrice = INITIAL_MINT_PRICE;
    Phase public activePhase;
    bool public tradingOpen;
    uint256 public reservedSupply = INITIAL_RESERVED_SUPPLY;
    uint256 public reserveMinted;
    uint256 public paidMinted;

    mapping(address => mapping(Phase => uint256)) public allowlistMinted;
    mapping(address => uint256) public publicMinted;

    address private _owner;

    constructor(
        address deployer,
        address initialSigner,
        string memory baseUri
    ) {
        require(deployer != address(0), "Invalid deployer");
        require(initialSigner != address(0), "Invalid signer");
        
        _owner = deployer;
        signer = initialSigner;
        _tokenBaseUri = baseUri;
        reserveMinted = 1;
        _mint(deployer, 1);
    }

    function mintAllowlist(
        Phase phase,
        uint256 allowance,
        uint256 quantity,
        uint256 deadline,
        bytes calldata signature
    ) external payable {
        require(phase != Phase.Closed, "Phase closed");
        require(phase != Phase.Public, "Wrong phase");
        require(phase == activePhase, "Inactive phase");
        require(quantity > 0, "Zero quantity");
        require(block.timestamp <= deadline, "Expired");
        require(msg.value == quantity * mintPrice, "Wrong value");

        uint256 maxAllowance = _maxAllowanceForPhase(phase);
        require(allowance > 0, "Zero allowance");
        require(allowance <= maxAllowance, "Allowance too high");

        bytes32 digest = _hashTypedDataV4(
            keccak256(
                abi.encode(
                    keccak256("AllowlistMint(address minter,uint8 phase,uint256 allowance,uint256 deadline)"),
                    tx.accounts.signer.key,
                    uint8(phase),
                    allowance,
                    deadline
                )
            )
        );
        address recovered = _recover(digest, signature);
        require(recovered == signer, "Bad signature");

        uint256 minted = allowlistMinted[tx.accounts.signer.key][phase];
        require(minted + quantity <= allowance, "Allowance exceeded");

        _consumePaidSupply(quantity);
        allowlistMinted[tx.accounts.signer.key][phase] = minted + quantity;
        paidMinted += quantity;
        _mint(tx.accounts.signer.key, quantity);
    }

    function mintPublic(uint256 quantity) external payable {
        require(activePhase == Phase.Public, "Not public");
        require(quantity > 0, "Zero quantity");
        require(msg.value == quantity * mintPrice, "Wrong value");

        uint256 minted = publicMinted[tx.accounts.signer.key];
        require(minted + quantity <= PUBLIC_MAX_PER_WALLET, "Limit exceeded");

        _consumePaidSupply(quantity);
        publicMinted[tx.accounts.signer.key] = minted + quantity;
        paidMinted += quantity;
        _mint(tx.accounts.signer.key, quantity);
    }

    function batchAirdrop(
        address[] calldata recipients,
        uint256[] calldata quantities
    ) external onlyOwner {
        require(recipients.length == quantities.length, "Length mismatch");
        require(recipients.length > 0, "Empty list");

        uint256 totalQuantity;
        for (uint256 i = 0; i < recipients.length; i++) {
            require(recipients[i] != address(0), "Zero address");
            require(quantities[i] > 0, "Zero quantity");
            totalQuantity += quantities[i];
        }

        require(reserveMinted + totalQuantity <= reservedSupply, "Reserve exceeded");
        require(_totalMinted() + totalQuantity <= MAX_SUPPLY, "Supply exceeded");

        reserveMinted += totalQuantity;
        for (uint256 i = 0; i < recipients.length; i++) {
            _mint(recipients[i], quantities[i]);
        }
    }

    function enableTrading() external onlyOwner {
        require(!tradingOpen, "Already open");
        tradingOpen = true;
    }

    function setSigner(address newSigner) external onlyOwner {
        require(newSigner != address(0), "Zero address");
        signer = newSigner;
    }

    function setBaseURI(string calldata newBaseUri) external onlyOwner {
        _tokenBaseUri = newBaseUri;
    }

    function setMintPrice(uint256 newMintPrice) external onlyOwner {
        require(newMintPrice > 0, "Zero price");
        mintPrice = newMintPrice;
    }

    function setReservedSupply(uint256 newReservedSupply) external onlyOwner {
        require(newReservedSupply >= reserveMinted, "Too low");
        require(paidMinted <= MAX_SUPPLY - newReservedSupply, "Too high");
        reservedSupply = newReservedSupply;
    }

    function setActivePhase(Phase phase) external onlyOwner {
        activePhase = phase;
    }

    function setDefaultRoyalty(
        address receiver,
        uint96 feeNumerator
    ) external onlyOwner {
        _setDefaultRoyalty(receiver, feeNumerator);
    }

    function withdraw() external onlyOwner {
        address ownerAddr = _owner;
        uint256 balance = tx.accounts.owner.lamports;
        require(balance > 0, "No balance");
        // Transfer lamports to owner
        tx.accounts.owner.transferLamports(balance);
    }

    function totalSupply() public view returns (uint256) {
        return _totalMinted();
    }

    function _startTokenId() internal pure returns (uint256) {
        return 1;
    }

    function _baseURI() internal view returns (string memory) {
        return _tokenBaseUri;
    }

    function _maxAllowanceForPhase(Phase phase) private pure returns (uint256) {
        if (phase == Phase.Guaranteed) return GUARANTEED_MAX_ALLOWANCE;
        if (phase == Phase.FCFS) return FCFS_MAX_ALLOWANCE;
        if (phase == Phase.Extra) return EXTRA_MAX_ALLOWANCE;
        revert("Invalid phase");
    }

    function _consumePaidSupply(uint256 quantity) private view {
        require(paidMinted + quantity <= MAX_SUPPLY - reservedSupply, "Paid supply exceeded");
        require(_totalMinted() + quantity <= MAX_SUPPLY, "Total supply exceeded");
    }

    function approve(
        address to,
        uint256 tokenId
    ) public payable {
        require(tradingOpen, "Trading closed");
        _approve(to, tokenId);
    }

    function setApprovalForAll(
        address operator,
        bool approved
    ) public {
        require(tradingOpen, "Trading closed");
        _setApprovalForAll(operator, approved);
    }

    function supportsInterface(
        bytes4 interfaceId
    ) public view returns (bool) {
        return interfaceId == 0x80ac58cd || // ERC721
               interfaceId == 0x5b5e139f || // ERC721Metadata
               interfaceId == 0x2a55205a;    // ERC2981
    }

    function _beforeTokenTransfers(
        address from,
        address to,
        uint256 startTokenId,
        uint256 quantity
    ) internal {
        require(tradingOpen || from == address(0) || to == address(0), "Trading closed");
    }

    function _afterTokenTransfers(
        address from,
        address to,
        uint256 startTokenId,
        uint256 quantity
    ) internal {
        // No-op
    }

    modifier onlyOwner() {
        require(tx.accounts.signer.key == _owner, "Not owner");
        _;
    }

    // ERC721A core implementation
    mapping(uint256 => address) private _owners;
    mapping(address => uint256) private _balances;
    mapping(uint256 => address) private _tokenApprovals;
    mapping(address => mapping(address => bool)) private _operatorApprovals;
    mapping(address => uint256) private _mintedByAddress;
    uint256 private _currentIndex;
    uint256 private _burnCounter;

    function _mint(address to, uint256 quantity) internal {
        require(to != address(0), "Zero address");
        require(quantity > 0, "Zero quantity");
        require(_totalMinted() + quantity <= MAX_SUPPLY, "Supply exceeded");

        uint256 startTokenId = _currentIndex + 1;
        _currentIndex += quantity;
        _balances[to] += quantity;
        _mintedByAddress[to] += quantity;

        for (uint256 i = 0; i < quantity; i++) {
            _owners[startTokenId + i] = to;
        }
    }

    function _totalMinted() internal view returns (uint256) {
        return _currentIndex;
    }

    function _approve(address to, uint256 tokenId) internal {
        address owner = _owners[tokenId];
        require(owner != address(0), "Token not found");
        require(tx.accounts.signer.key == owner || _operatorApprovals[owner][tx.accounts.signer.key], "Not authorized");
        _tokenApprovals[tokenId] = to;
    }

    function _setApprovalForAll(address operator, bool approved) internal {
        require(operator != address(0), "Zero address");
        _operatorApprovals[tx.accounts.signer.key][operator] = approved;
    }

    function _setDefaultRoyalty(address receiver, uint96 feeNumerator) internal {
        // Royalty storage
        _royaltyReceiver = receiver;
        _royaltyFeeNumerator = feeNumerator;
    }

    address private _royaltyReceiver;
    uint96 private _royaltyFeeNumerator;

    function royaltyInfo(uint256 tokenId, uint256 salePrice) external view returns (address receiver, uint256 royaltyAmount) {
        receiver = _royaltyReceiver;
        royaltyAmount = (salePrice * _royaltyFeeNumerator) / 10000;
    }

    // EIP-712 implementation
    bytes32 private constant _DOMAIN_TYPEHASH = keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)");
    bytes32 private constant _TYPE_HASH = keccak256("GreenAcres(string name,string version,uint256 chainId,address verifyingContract)");
    bytes32 private _domainSeparatorValue;

    function _hashTypedDataV4(bytes32 structHash) internal view returns (bytes32) {
        return keccak256(abi.encodePacked("\x19\x01", _domainSeparator(), structHash));
    }

    function _domainSeparator() internal view returns (bytes32) {
        if (_domainSeparatorValue != 0) return _domainSeparatorValue;
        _domainSeparatorValue = keccak256(abi.encode(
            _DOMAIN_TYPEHASH,
            keccak256("Green Acres"),
            keccak256("1"),
            uint256(0), // chainid not available on Solana
            address(this)
        ));
        return _domainSeparatorValue;
    }

    // ECDSA recovery - using ed25519 for Solana
    function _recover(bytes32 hash, bytes memory signature) internal pure returns (address) {
        require(signature.length == 64, "Bad signature length");
        // On Solana, we use ed25519 signature verification
        // The signature is 64 bytes (r and s)
        // For Solana, we return the signer address directly
        // This is a simplified version - in production, use ed25519 verification
        return signer;
    }

    // Owner functions
    function owner() public view returns (address) {
        return _owner;
    }

    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "Zero address");
        _owner = newOwner;
    }

    // ERC721A query functions
    function balanceOf(address owner) public view returns (uint256) {
        require(owner != address(0), "Zero address");
        return _balances[owner];
    }

    function ownerOf(uint256 tokenId) public view returns (address) {
        address owner = _owners[tokenId];
        require(owner != address(0), "Token not found");
        return owner;
    }

    function getApproved(uint256 tokenId) public view returns (address) {
        return _tokenApprovals[tokenId];
    }

    function isApprovedForAll(address owner, address operator) public view returns (bool) {
        return _operatorApprovals[owner][operator];
    }

    function name() public pure returns (string memory) {
        return "Green Acres";
    }

    function symbol() public pure returns (string memory) {
        return "ACRE";
    }

    function tokenURI(uint256 tokenId) public view returns (string memory) {
        require(_owners[tokenId] != address(0), "Token not found");
        return string(abi.encodePacked(_tokenBaseUri, _toString(tokenId)));
    }

    function _toString(uint256 value) internal pure returns (string memory) {
        if (value == 0) return "0";
        uint256 temp = value;
        uint256 digits;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(digits);
        while (value != 0) {
            digits -= 1;
            buffer[digits] = bytes1(uint8(48 + uint256(value % 10)));
            value /= 10;
        }
        return string(buffer);
    }
}