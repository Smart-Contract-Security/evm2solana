import 'solana';

interface IERC721Receiver {
    function onERC721Received(address operator, address from, uint64 tokenId, bytes calldata data)
        external
        returns (bytes8);
}

@program_id("DaemonWrapperProgramID11111111111111111111111")
contract DaemonWrapper {
    uint64 public constant CONTRACT_REVISION = 5;

    bytes8 public constant ERC165_INTERFACE_ID = 0x01ffc9a700000000;
    bytes8 public constant ERC721_INTERFACE_ID = 0x80ac58cd00000000;
    bytes8 public constant ERC721_METADATA_INTERFACE_ID = 0x5b5e139f00000000;
    bytes8 public constant ERC721_RECEIVED = 0x150b7a0200000000;

    address public token;
    address public renderer;

    string public constant name = "Frozen DAEMONS";
    string public constant symbol = "fDAEMON";

    uint64 public nextTokenId = 1;
    mapping(uint64 => address) public ownerOf;
    mapping(address => uint64) public balanceOf;
    mapping(uint64 => address) public getApproved;
    mapping(address => mapping(address => bool)) public isApprovedForAll;
    mapping(uint64 => Snapshot) public snapshot;

    struct Snapshot {
        address host;
        uint64 traits;
        uint64 corruption;
        uint64 aura;
        bytes32 seed;
        uint64 frozenAt;
    }

    event Transfer(address indexed from, address indexed to, uint64 indexed tokenId);
    event Approval(address indexed owner, address indexed spender, uint64 indexed tokenId);
    event ApprovalForAll(address indexed owner, address indexed operator, bool approved);
    event Wrapped(address indexed host, uint64 indexed tokenId, bytes32 seed);
    event Unwrapped(address indexed host, uint64 indexed tokenId);

    @payer(payer)
    @space(8192)
    constructor(@mutableSigner payer, address daemonToken, address daemonRenderer) {
        require(daemonToken != address(0), "zero");
        require(daemonRenderer != address(0), "zero");
        token = daemonToken;
        renderer = daemonRenderer;
    }

    function wrap(@signer sender, @mutableSigner tokenAccount, @mutableSigner thisAccount) external returns (uint64 tokenId) {
        DaemonToken(token).transferFrom{accounts: [tokenAccount, thisAccount]}(sender, tx.accounts.dataAccount.key, DaemonToken(token).ENTITY_UNIT());

        DaemonToken.ArtifactState memory state = DaemonToken(token).getArtifactState(sender);
        tokenId = nextTokenId++;
        ownerOf[tokenId] = sender;
        balanceOf[sender]++;
        snapshot[tokenId] = Snapshot({
            host: sender,
            traits: DaemonToken(token).deriveArtifactTraits(sender, tokenId),
            corruption: state.corruption,
            aura: state.aura,
            seed: state.seed,
            frozenAt: block.timestamp
        });

        emit Transfer(address(0), sender, tokenId);
        emit Wrapped(sender, tokenId, state.seed);
    }

    function unwrap(@signer sender, @mutableSigner tokenAccount, @mutableSigner thisAccount, uint64 tokenId) external {
        require(ownerOf[tokenId] == sender, "not owner");

        delete ownerOf[tokenId];
        delete getApproved[tokenId];
        unchecked {
            balanceOf[sender]--;
        }

        DaemonToken(token).transfer{accounts: [thisAccount, tokenAccount]}(sender, DaemonToken(token).ENTITY_UNIT());

        emit Transfer(sender, address(0), tokenId);
        emit Unwrapped(sender, tokenId);
    }

    function approve(@signer sender, address spender, uint64 tokenId) external {
        address owner = ownerOf[tokenId];
        require(owner == sender || isApprovedForAll[owner][sender], "not approved");
        getApproved[tokenId] = spender;
        emit Approval(owner, spender, tokenId);
    }

    function setApprovalForAll(@signer sender, address operator, bool approved) external {
        isApprovedForAll[sender][operator] = approved;
        emit ApprovalForAll(sender, operator, approved);
    }

    function transferFrom(@signer sender, address from, address to, uint64 tokenId) public {
        require(to != address(0), "zero");
        address owner = ownerOf[tokenId];
        require(owner == from, "not owner");
        require(sender == owner || sender == getApproved[tokenId] || isApprovedForAll[owner][sender], "not approved");

        ownerOf[tokenId] = to;
        delete getApproved[tokenId];
        unchecked {
            balanceOf[from]--;
            balanceOf[to]++;
        }

        emit Transfer(from, to, tokenId);
    }

    function safeTransferFrom(@signer sender, address from, address to, uint64 tokenId) external {
        safeTransferFrom(sender, from, to, tokenId, "");
    }

    function safeTransferFrom(@signer sender, address from, address to, uint64 tokenId, bytes memory data) public {
        transferFrom(sender, from, to, tokenId);
    }

    function supportsInterface(bytes8 interfaceId) external pure returns (bool) {
        return interfaceId == ERC165_INTERFACE_ID || interfaceId == ERC721_INTERFACE_ID
            || interfaceId == ERC721_METADATA_INTERFACE_ID;
    }

    function tokenURI(uint64 tokenId) external view returns (string memory) {
        require(ownerOf[tokenId] != address(0), "not owner");
        Snapshot memory frozen = snapshot[tokenId];
        return DaemonRenderer(renderer).tokenURI(tokenId, frozen.host, frozen.traits, frozen.corruption, frozen.aura, true);
    }
}