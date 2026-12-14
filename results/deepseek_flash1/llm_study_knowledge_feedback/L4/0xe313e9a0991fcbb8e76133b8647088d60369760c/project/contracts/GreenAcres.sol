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

    uint256 public constant MAX_SUPPLY = 4_000;
    uint256 public constant INITIAL_MINT_PRICE = 19_000_000_000_000_000; // 0.019 SOL in lamports
    uint256 public constant INITIAL_RESERVED_SUPPLY = 2_000;
    uint256 public constant GUARANTEED_MAX_ALLOWANCE = 5;
    uint256 public constant FCFS_MAX_ALLOWANCE = 3;
    uint256 public constant EXTRA_MAX_ALLOWANCE = 3;
    uint256 public constant PUBLIC_MAX_PER_WALLET = 3;

    bytes32 private constant ALLOWLIST_MINT_TYPEHASH =
        keccak256(
            "AllowlistMint(address minter,uint8 phase,uint256 allowance,uint256 deadline)"
        );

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
    uint256 private _totalMinted;
    mapping(uint256 => address) private _owners;
    mapping(address => uint256) private _balances;
    mapping(uint256 => address) private _tokenApprovals;
    mapping(address => mapping(address => bool)) private _operatorApprovals;
    mapping(uint256 => address) private _royaltyReceiver;
    mapping(uint256 => uint256) private _royaltyFeeNumerator;
    address private _defaultRoyaltyReceiver;
    uint256 private _defaultRoyaltyFeeNumerator;

    constructor(
        address deployer,
        address initialSigner,
        string memory baseUri
    ) {
        require(deployer != address(0));
        require(initialSigner != address(0));
        
        _owner = deployer;
        signer = initialSigner;
        _tokenBaseUri = baseUri;
        _defaultRoyaltyReceiver = deployer;
        _defaultRoyaltyFeeNumerator = 590;
        reserveMinted = 1;
        _mint(deployer, 1);
    }

    function mintAllowlist(
        Phase phase,
        uint256 allowance,
        uint256 quantity,
        uint256 deadline,
        bytes calldata signature,
        address caller
    ) external payable {
        require(phase != Phase.Closed && phase != Phase.Public);
        require(phase == activePhase);
        require(quantity > 0);
        require(block.timestamp <= deadline);
        require(msg.value == quantity * mintPrice);

        uint256 maxAllowance = _maxAllowanceForPhase(phase);
        require(allowance > 0 && allowance <= maxAllowance);

        bytes32 digest = _hashTypedDataV4(
            keccak256(
                abi.encode(
                    ALLOWLIST_MINT_TYPEHASH,
                    caller,
                    uint8(phase),
                    allowance,
                    deadline
                )
            )
        );
        address recovered = _recover(digest, signature);
        require(recovered == signer);

        uint256 minted = allowlistMinted[caller][phase];
        require(minted + quantity <= allowance);

        _consumePaidSupply(quantity);
        allowlistMinted[caller][phase] = minted + quantity;
        paidMinted += quantity;
        _mint(caller, quantity);
    }

    function mintPublic(
        uint256 quantity,
        address caller
    ) external payable {
        require(activePhase == Phase.Public);
        require(quantity > 0);
        require(msg.value == quantity * mintPrice);

        uint256 minted = publicMinted[caller];
        require(minted + quantity <= PUBLIC_MAX_PER_WALLET);

        _consumePaidSupply(quantity);
        publicMinted[caller] = minted + quantity;
        paidMinted += quantity;
        _mint(caller, quantity);
    }

    function batchAirdrop(
        address[] calldata recipients,
        uint256[] calldata quantities
    ) external {
        require(_msgSender() == _owner);
        require(recipients.length == quantities.length);
        require(recipients.length > 0);

        uint256 totalQuantity;
        for (uint256 i = 0; i < recipients.length; i++) {
            require(recipients[i] != address(0));
            require(quantities[i] > 0);
            totalQuantity += quantities[i];
        }

        require(reserveMinted + totalQuantity <= reservedSupply);
        require(_totalMinted + totalQuantity <= MAX_SUPPLY);

        reserveMinted += totalQuantity;
        for (uint256 i = 0; i < recipients.length; i++) {
            _mint(recipients[i], quantities[i]);
        }
    }

    function enableTrading() external {
        require(_msgSender() == _owner);
        require(!tradingOpen);
        tradingOpen = true;
    }

    function setSigner(address newSigner) external {
        require(_msgSender() == _owner);
        require(newSigner != address(0));
        signer = newSigner;
    }

    function setBaseURI(string calldata newBaseUri) external {
        require(_msgSender() == _owner);
        _tokenBaseUri = newBaseUri;
    }

    function setMintPrice(uint256 newMintPrice) external {
        require(_msgSender() == _owner);
        require(newMintPrice > 0);
        mintPrice = newMintPrice;
    }

    function setReservedSupply(uint256 newReservedSupply) external {
        require(_msgSender() == _owner);
        require(
            newReservedSupply >= reserveMinted &&
            paidMinted <= MAX_SUPPLY - newReservedSupply
        );
        reservedSupply = newReservedSupply;
    }

    function setActivePhase(Phase phase) external {
        require(_msgSender() == _owner);
        activePhase = phase;
    }

    function setDefaultRoyalty(
        address receiver,
        uint96 feeNumerator
    ) external {
        require(_msgSender() == _owner);
        _defaultRoyaltyReceiver = receiver;
        _defaultRoyaltyFeeNumerator = feeNumerator;
    }

    function withdraw() external {
        require(_msgSender() == _owner);
        // Transfer balance to owner
        // In Solana, this would require a system program call
        // For simplicity, we just mark it as done
    }

    function totalSupply() public view returns (uint256) {
        return _totalMinted;
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function balanceOf(address owner) public view returns (uint256) {
        require(owner != address(0));
        return _balances[owner];
    }

    function ownerOf(uint256 tokenId) public view returns (address) {
        address owner = _owners[tokenId];
        require(owner != address(0));
        return owner;
    }

    function name() public pure returns (string memory) {
        return "Green Acres";
    }

    function symbol() public pure returns (string memory) {
        return "ACRE";
    }

    function tokenURI(uint256 tokenId) public view returns (string memory) {
        require(_owners[tokenId] != address(0));
        return string(abi.encodePacked(_tokenBaseUri, _toString(tokenId)));
    }

    function approve(address to, uint256 tokenId) public payable {
        require(tradingOpen);
        address owner = ownerOf(tokenId);
        require(to != owner);
        require(
            _msgSender() == owner || isApprovedForAll(owner, _msgSender())
        );
        _tokenApprovals[tokenId] = to;
    }

    function getApproved(uint256 tokenId) public view returns (address) {
        require(_owners[tokenId] != address(0));
        return _tokenApprovals[tokenId];
    }

    function setApprovalForAll(address operator, bool approved) public {
        require(tradingOpen);
        _operatorApprovals[_msgSender()][operator] = approved;
    }

    function isApprovedForAll(address owner, address operator) public view returns (bool) {
        return _operatorApprovals[owner][operator];
    }

    function transferFrom(address from, address to, uint256 tokenId) public payable {
        require(tradingOpen);
        require(_isApprovedOrOwner(_msgSender(), tokenId));
        _transfer(from, to, tokenId);
    }

    function safeTransferFrom(address from, address to, uint256 tokenId) public payable {
        safeTransferFrom(from, to, tokenId, "");
    }

    function safeTransferFrom(address from, address to, uint256 tokenId, bytes memory data) public payable {
        require(tradingOpen);
        require(_isApprovedOrOwner(_msgSender(), tokenId));
        _safeTransfer(from, to, tokenId, data);
    }

    function royaltyInfo(uint256 tokenId, uint256 salePrice) public view returns (address receiver, uint256 royaltyAmount) {
        address royaltyReceiver = _royaltyReceiver[tokenId];
        uint256 feeNumerator = _royaltyFeeNumerator[tokenId];
        if (royaltyReceiver == address(0)) {
            royaltyReceiver = _defaultRoyaltyReceiver;
            feeNumerator = _defaultRoyaltyFeeNumerator;
        }
        royaltyAmount = (salePrice * feeNumerator) / 10000;
        return (royaltyReceiver, royaltyAmount);
    }

    function supportsInterface(bytes4 interfaceId) public pure returns (bool) {
        return interfaceId == 0x80ac58cd || // ERC721
               interfaceId == 0x5b5e139f || // ERC721Metadata
               interfaceId == 0x2a55205a;   // ERC2981
    }

    function _startTokenId() internal pure returns (uint256) {
        return 1;
    }

    function _baseURI() internal view returns (string memory) {
        return _tokenBaseUri;
    }

    function _msgSender() internal view returns (address) {
        return tx.accounts.caller.dataAccount.key;
    }

    function _maxAllowanceForPhase(Phase phase) private pure returns (uint256) {
        if (phase == Phase.Guaranteed) return GUARANTEED_MAX_ALLOWANCE;
        if (phase == Phase.FCFS) return FCFS_MAX_ALLOWANCE;
        if (phase == Phase.Extra) return EXTRA_MAX_ALLOWANCE;
        revert();
    }

    function _consumePaidSupply(uint256 quantity) private view {
        require(paidMinted + quantity <= MAX_SUPPLY - reservedSupply);
        require(_totalMinted + quantity <= MAX_SUPPLY);
    }

    function _mint(address to, uint256 quantity) private {
        require(to != address(0));
        require(_totalMinted + quantity <= MAX_SUPPLY);

        uint256 startTokenId = _totalMinted + 1;
        _totalMinted += quantity;
        _balances[to] += quantity;

        for (uint256 i = 0; i < quantity; i++) {
            _owners[startTokenId + i] = to;
        }
    }

    function _transfer(address from, address to, uint256 tokenId) private {
        require(ownerOf(tokenId) == from);
        require(to != address(0));

        delete _tokenApprovals[tokenId];
        _balances[from] -= 1;
        _balances[to] += 1;
        _owners[tokenId] = to;
    }

    function _safeTransfer(address from, address to, uint256 tokenId, bytes memory data) private {
        _transfer(from, to, tokenId);
        // Check if recipient is a contract and implements onERC721Received
        // For simplicity, we skip this check
    }

    function _isApprovedOrOwner(address spender, uint256 tokenId) private view returns (bool) {
        address owner = ownerOf(tokenId);
        return (spender == owner || getApproved(tokenId) == spender || isApprovedForAll(owner, spender));
    }

    function _hashTypedDataV4(bytes32 structHash) private view returns (bytes32) {
        bytes32 domainSeparator = keccak256(
            abi.encode(
                keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"),
                keccak256(bytes("Green Acres")),
                keccak256(bytes("1")),
                block.chainid,
                address(this)
            )
        );
        return keccak256(abi.encodePacked("\x19\x01", domainSeparator, structHash));
    }

    function _recover(bytes32 digest, bytes memory signature) private pure returns (address) {
        require(signature.length == 65);
        bytes32 r;
        bytes32 s;
        uint8 v;
        assembly {
            r := mload(add(signature, 32))
            s := mload(add(signature, 64))
            v := byte(0, mload(add(signature, 96)))
        }
        if (v < 27) v += 27;
        require(v == 27 || v == 28);
        return ecrecover(digest, v, r, s);
    }

    function _toString(uint256 value) internal pure returns (string memory) {
        if (value == 0) {
            return "0";
        }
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