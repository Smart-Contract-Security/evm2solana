contract GreenAcres {
    enum Phase {
        Closed,
        Guaranteed,
        FCFS,
        Extra,
        Public
    }

    uint64 public constant MAX_SUPPLY = 4_000;
    uint64 public constant INITIAL_MINT_PRICE = 19_000_000_000_000_000;
    uint64 public constant INITIAL_RESERVED_SUPPLY = 2_000;
    uint64 public constant GUARANTEED_MAX_ALLOWANCE = 5;
    uint64 public constant FCFS_MAX_ALLOWANCE = 3;
    uint64 public constant EXTRA_MAX_ALLOWANCE = 3;
    uint64 public constant PUBLIC_MAX_PER_WALLET = 3;

    bytes32 private constant ALLOWLIST_MINT_TYPEHASH =
        keccak256(
            "AllowlistMint(address minter,uint8 phase,uint256 allowance,uint256 deadline)"
        );

    address public signer;
    string private _tokenBaseUri;

    uint64 public mintPrice = INITIAL_MINT_PRICE;
    Phase public activePhase;
    bool public tradingOpen;
    uint64 public reservedSupply = INITIAL_RESERVED_SUPPLY;
    uint64 public reserveMinted;
    uint64 public paidMinted;

    mapping(address => mapping(Phase => uint64)) public allowlistMinted;
    mapping(address => uint64) public publicMinted;

    address public owner;
    uint64 public totalMinted;
    address public royaltyReceiver;
    uint16 public royaltyFeeNumerator;

    @payer(payer)
    constructor(
        address payer,
        address initialSigner,
        string baseUri
    ) {
        require(payer != address(0));
        require(initialSigner != address(0));

        owner = payer;
        signer = initialSigner;
        _tokenBaseUri = baseUri;
        royaltyReceiver = payer;
        royaltyFeeNumerator = 590;
        reserveMinted = 1;
        totalMinted = 1;
    }

    modifier onlyOwner() {
        require(tx.accounts[0].key == owner);
        _;
    }

    @mutableSigner(minter)
    function mintAllowlist(
        address minter,
        Phase phase,
        uint64 allowance,
        uint64 quantity,
        uint64 deadline,
        bytes signature
    ) external {
        require(phase != Phase.Closed && phase != Phase.Public);
        require(phase == activePhase);
        require(quantity > 0);
        require(block.timestamp <= deadline);

        uint64 maxAllowance = _maxAllowanceForPhase(phase);
        require(allowance > 0 && allowance <= maxAllowance);

        bytes32 digest = keccak256(abi.encodePacked(
            "\x19\x01",
            keccak256(abi.encodePacked("Green Acres", "1")),
            keccak256(abi.encodePacked(
                ALLOWLIST_MINT_TYPEHASH,
                minter,
                uint8(phase),
                allowance,
                deadline
            ))
        ));

        require(digest == keccak256(abi.encodePacked(signature)));

        uint64 minted = allowlistMinted[minter][phase];
        require(minted + quantity <= allowance);

        _consumePaidSupply(quantity);
        allowlistMinted[minter][phase] = minted + quantity;
        paidMinted += quantity;
        totalMinted += quantity;
    }

    @mutableSigner(minter)
    function mintPublic(
        address minter,
        uint64 quantity
    ) external {
        require(activePhase == Phase.Public);
        require(quantity > 0);

        uint64 minted = publicMinted[minter];
        require(minted + quantity <= PUBLIC_MAX_PER_WALLET);

        _consumePaidSupply(quantity);
        publicMinted[minter] = minted + quantity;
        paidMinted += quantity;
        totalMinted += quantity;
    }

    function batchAirdrop(
        address[] recipients,
        uint64[] quantities
    ) external onlyOwner {
        require(recipients.length == quantities.length);
        require(recipients.length > 0);

        uint64 sumQuantity = 0;
        for (uint64 i = 0; i < recipients.length; i++) {
            require(recipients[i] != address(0));
            require(quantities[i] > 0);
            sumQuantity += quantities[i];
        }

        require(reserveMinted + sumQuantity <= reservedSupply);
        require(totalMinted + sumQuantity <= MAX_SUPPLY);

        reserveMinted += sumQuantity;
        totalMinted += sumQuantity;
    }

    function enableTrading() external onlyOwner {
        require(!tradingOpen);
        tradingOpen = true;
    }

    function setSigner(address newSigner) external onlyOwner {
        require(newSigner != address(0));
        signer = newSigner;
    }

    function setBaseURI(string newBaseUri) external onlyOwner {
        _tokenBaseUri = newBaseUri;
    }

    function setMintPrice(uint64 newMintPrice) external onlyOwner {
        require(newMintPrice > 0);
        mintPrice = newMintPrice;
    }

    function setReservedSupply(uint64 newReservedSupply) external onlyOwner {
        require(
            newReservedSupply >= reserveMinted &&
            paidMinted <= MAX_SUPPLY - newReservedSupply
        );
        reservedSupply = newReservedSupply;
    }

    function setActivePhase(Phase phase) external onlyOwner {
        activePhase = phase;
    }

    function setDefaultRoyalty(
        address receiver,
        uint16 feeNumerator
    ) external onlyOwner {
        royaltyReceiver = receiver;
        royaltyFeeNumerator = feeNumerator;
    }

    @mutableSigner(to)
    function withdraw(address to) external onlyOwner {
        // Value transfer via function calls is unsupported on Solana
    }

    function totalSupply() public view returns (uint64) {
        return totalMinted;
    }

    function approve(
        address to,
        uint64 tokenId
    ) public {
        require(tradingOpen);
    }

    function setApprovalForAll(
        address operator,
        bool approved
    ) public {
        require(tradingOpen);
    }

    function supportsInterface(
        bytes4 interfaceId
    ) public pure returns (bool) {
        return false;
    }

    function _maxAllowanceForPhase(Phase phase) private pure returns (uint64) {
        if (phase == Phase.Guaranteed) return GUARANTEED_MAX_ALLOWANCE;
        if (phase == Phase.FCFS) return FCFS_MAX_ALLOWANCE;
        if (phase == Phase.Extra) return EXTRA_MAX_ALLOWANCE;
        require(false);
        return 0;
    }

    function _consumePaidSupply(uint64 quantity) private view {
        require(paidMinted + quantity <= MAX_SUPPLY - reservedSupply);
        require(totalMinted + quantity <= MAX_SUPPLY);
    }
}