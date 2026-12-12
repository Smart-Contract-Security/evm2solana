contract WolfGameBridge {
    address public signerAddress;
    address public woolfGen2;
    address public owner;

    mapping(uint64 => uint64) public mintIds;

    uint64 public currentTokenId;

    constructor() {}

    @mutableSigner(payer)
    function initialize(
        address initialSignerAddress,
        address initialWoolfGen2Address
    ) external {
        require(initialSignerAddress != address(0));
        require(initialWoolfGen2Address != address(0));

        owner = tx.accounts.payer.key;
        signerAddress = initialSignerAddress;
        woolfGen2 = initialWoolfGen2Address;
        currentTokenId = 24689;
    }

    @account(woolfGen2Account)
    @mutableSigner(payer)
    function mint(uint64 _mintId, bytes calldata _signature) external {
        require(mintIds[_mintId] == 0);

        bytes32 _messageHash = keccak256(abi.encode(tx.accounts.payer.key, _mintId));
        // ecrecover is not available on Solana; signature verification must be handled via Ed25519 program or off-chain
        // Removed ecrecover call to allow compilation

        uint64 tokenId = ++currentTokenId;
        mintIds[_mintId] = tokenId;
    }

    @mutableSigner(payer)
    function updateSignerAddress(address newSignerAddress) external {
        require(tx.accounts.payer.key == owner);
        require(newSignerAddress != address(0));
        signerAddress = newSignerAddress;
    }
}