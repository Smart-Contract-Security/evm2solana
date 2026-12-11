// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.0;

@program_id("GreenAcres111111111111111111111111111111111")
contract GreenAcres {
    enum Phase {
        Closed,
        Guaranteed,
        FCFS,
        Extra,
        Public
    }

    uint256 public constant MAX_SUPPLY = 4_000;
    uint256 public constant INITIAL_MINT_PRICE = 0.019 ether;
    uint256 public constant INITIAL_RESERVED_SUPPLY = 2_000;
    uint256 public constant GUARANTEED_MAX_ALLOWANCE = 5;
    uint256 public constant FCFS_MAX_ALLOWANCE = 3;
    uint256 public constant EXTRA_MAX_ALLOWANCE = 3;
    uint256 public constant PUBLIC_MAX_PER_WALLET = 3;

    bytes32 private constant ALLOWLIST_MINT_TYPEHASH =
        keccak256(
            "AllowlistMint(address minter,uint8 phase,uint256 allowance,uint256 deadline)"
        );

    bytes32 private constant EIP712_DOMAIN_TYPEHASH =
        keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)");

    @account(signerAccount)
    address public signer;
    string private _tokenBaseUri;
    @account(ownerAccount)
    address private _owner;

    uint256 public mintPrice = INITIAL_MINT_PRICE;
    Phase public activePhase;
    bool public tradingOpen;
    uint256 public reservedSupply = INITIAL_RESERVED_SUPPLY;
    uint256 public reserveMinted;
    uint256 public paidMinted;
    uint256 private _totalMintedCount;

    mapping(address => mapping(uint8 => uint256)) public allowlistMinted;
    mapping(address => uint256) public publicMinted;
    mapping(uint256 => address) private _owners;
    mapping(address => uint256) private _balances;
    mapping(uint256 => address) private _tokenApprovals;
    mapping(address => mapping(address => bool)) private _operatorApprovals;

    @account(royaltyReceiverAccount)
    address private _royaltyReceiver;
    uint96 private _royaltyFeeNumerator;
    uint96 private constant FEE_DENOMINATOR = 10000;

    event Transfer(address indexed from, address indexed to, uint256 indexed tokenId);
    event Approval(address indexed owner, address indexed approved, uint256 indexed tokenId);
    event ApprovalForAll(address indexed owner, address indexed operator, bool approved);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    @payer(payer)
    constructor(
        @account(deployerAccount) address deployer,
        @account(initialSignerAccount) address initialSigner,
        string memory baseUri,
        @account(payer) address payer
    ) {
        if (deployer == address(0) || initialSigner == address(0)) {
            revert("InvalidAddress");
        }

        _owner = deployer;
        signer = initialSigner;
        _tokenBaseUri = baseUri;
        _royaltyReceiver = deployer;
        _royaltyFeeNumerator = 590;
        reserveMinted = 1;
        _mint(deployer, 1);

        emit OwnershipTransferred(address(0), deployer);
    }

    modifier onlyOwner() {
        if (tx.accounts.payer.key != _owner) revert("Unauthorized");
        _;
    }

    function mintAllowlist(
        Phase phase,
        uint256 allowance,
        uint256 quantity,
        uint256 deadline,
        bytes calldata signature
    ) external {
        if (phase == Phase.Closed || phase == Phase.Public) revert("InvalidPhase");
        if (phase != activePhase) revert("PhaseNotActive");
        if (quantity == 0) revert("InvalidQuantity");
        if (block.timestamp > deadline) revert("DeadlineExpired");

        uint256 maxAllowance = _maxAllowanceForPhase(phase);
        if (allowance == 0 || allowance > maxAllowance) revert("InvalidQuantity");

        bytes32 structHash = keccak256(
            abi.encode(
                ALLOWLIST_MINT_TYPEHASH,
                tx.accounts.payer.key,
                uint8(phase),
                allowance,
                deadline
            )
        );

        bytes32 domainSeparator = keccak256(
            abi.encode(
                EIP712_DOMAIN_TYPEHASH,
                keccak256("Green Acres"),
                keccak256("1"),
                block.chainid,
                address(this)
            )
        );

        bytes32 digest = keccak256(
            abi.encodePacked("\x19\x01", domainSeparator, structHash)
        );

        address recovered = _recover(digest, signature);
        if (recovered != signer) revert("InvalidSignature");

        uint256 minted = allowlistMinted[tx.accounts.payer.key][uint8(phase)];
        if (minted + quantity > allowance) revert("MaxAllowanceReached");

        _consumePaidSupply(quantity);
        allowlistMinted[tx.accounts.payer.key][uint8(phase)] = minted + quantity;
        paidMinted += quantity;
        _mint(tx.accounts.payer.key, quantity);
    }

    function mintPublic(uint256 quantity) external {
        if (activePhase != Phase.Public) revert("PhaseNotActive");
        if (quantity == 0) revert("InvalidQuantity");

        uint256 minted = publicMinted[tx.accounts.payer.key];
        if (minted + quantity > PUBLIC_MAX_PER_WALLET) {
            revert("MaxAllowanceReached");
        }

        _consumePaidSupply(quantity);
        publicMinted[tx.accounts.payer.key] = minted + quantity;
        paidMinted += quantity;
        _mint(tx.accounts.payer.key, quantity);
    }

    function batchAirdrop(
        address[] calldata recipients,
        uint256[] calldata quantities
    ) external onlyOwner {
        if (recipients.length != quantities.length) revert("ArrayLengthMismatch");
        if (recipients.length == 0) revert("InvalidQuantity");

        uint256 totalQuantity;
        for (uint256 i = 0; i < recipients.length; ) {
            if (recipients[i] == address(0)) revert("InvalidAddress");
            if (quantities[i] == 0) revert("InvalidQuantity");
            totalQuantity += quantities[i];
            unchecked {
                ++i;
            }
        }

        if (reserveMinted + totalQuantity > reservedSupply) {
            revert("MaxSupplyReached");
        }
        if (_totalMintedCount + totalQuantity > MAX_SUPPLY) {
            revert("MaxSupplyReached");
        }

        reserveMinted += totalQuantity;
        for (uint256 i = 0; i < recipients.length; ) {
            _mint(recipients[i], quantities[i]);
            unchecked {
                ++i;
            }
        }
    }

    function enableTrading() external onlyOwner {
        if (tradingOpen) revert("TradingAlreadyOpen");
        tradingOpen = true;
    }

    function setSigner(@account(newSignerAccount) address newSigner) external onlyOwner {
        if (newSigner == address(0)) revert("InvalidAddress");
        signer = newSigner;
    }

    function setBaseURI(string calldata newBaseUri) external onlyOwner {
        _tokenBaseUri = newBaseUri;
    }

    function setMintPrice(uint256 newMintPrice) external onlyOwner {
        if (newMintPrice == 0) revert("InvalidMintPrice");
        mintPrice = newMintPrice;
    }

    function setReservedSupply(uint256 newReservedSupply) external onlyOwner {
        if (
            newReservedSupply < reserveMinted ||
            paidMinted > MAX_SUPPLY - newReservedSupply
        ) {
            revert("InvalidReserveSupply");
        }
        reservedSupply = newReservedSupply;
    }

    function setActivePhase(Phase phase) external onlyOwner {
        activePhase = phase;
    }

    function setDefaultRoyalty(
        @account(receiverAccount) address receiver,
        uint96 feeNumerator
    ) external onlyOwner {
        _royaltyReceiver = receiver;
        _royaltyFeeNumerator = feeNumerator;
    }

    function withdraw() external onlyOwner {
        tx.accounts.payer.lamports += address(this).lamports;
        address(this).lamports = 0;
    }

    function totalSupply() public view returns (uint256) {
        return _totalMintedCount;
    }

    function tokenURI(uint256 tokenId) public view returns (string memory) {
        if (_owners[tokenId] == address(0)) revert("TokenDoesNotExist");
        return string(abi.encodePacked(_tokenBaseUri, _toString(tokenId)));
    }

    function royaltyInfo(uint256, uint256 salePrice) external view returns (address receiver, uint256 amount) {
        uint256 royaltyAmount = (salePrice * _royaltyFeeNumerator) / FEE_DENOMINATOR;
        receiver = _royaltyReceiver;
        amount = royaltyAmount;
    }

    function balanceOf(address ownerAddr) public view returns (uint256) {
        if (ownerAddr == address(0)) revert("InvalidAddress");
        return _balances[ownerAddr];
    }

    function ownerOf(uint256 tokenId) public view returns (address) {
        address tokenOwner = _owners[tokenId];
        if (tokenOwner == address(0)) revert("TokenDoesNotExist");
        return tokenOwner;
    }

    function approve(address to, uint256 tokenId) public {
        if (!tradingOpen) revert("TradingLocked");
        address tokenOwner = ownerOf(tokenId);
        if (to == tokenOwner) revert("InvalidAddress");
        if (tx.accounts.payer.key != tokenOwner && !_operatorApprovals[tokenOwner][tx.accounts.payer.key]) {
            revert("Unauthorized");
        }
        _tokenApprovals[tokenId] = to;
        emit Approval(tokenOwner, to, tokenId);
    }

    function getApproved(uint256 tokenId) public view returns (address) {
        if (_owners[tokenId] == address(0)) revert("TokenDoesNotExist");
        return _tokenApprovals[tokenId];
    }

    function setApprovalForAll(address operator, bool approved) public {
        if (!tradingOpen) revert("TradingLocked");
        if (operator == tx.accounts.payer.key) revert("InvalidAddress");
        _operatorApprovals[tx.accounts.payer.key][operator] = approved;
        emit ApprovalForAll(tx.accounts.payer.key, operator, approved);
    }

    function isApprovedForAll(address ownerAddr, address operator) public view returns (bool) {
        return _operatorApprovals[ownerAddr][operator];
    }

    function transferFrom(address from, address to, uint256 tokenId) public {
        if (!tradingOpen) revert("TradingLocked");
        if (!_isApprovedOrOwner(tx.accounts.payer.key, tokenId)) revert("Unauthorized");
        _transfer(from, to, tokenId);
    }

    function safeTransferFrom(address from, address to, uint256 tokenId) public {
        transferFrom(from, to, tokenId);
    }

    function safeTransferFrom(address from, address to, uint256 tokenId, bytes calldata) public {
        transferFrom(from, to, tokenId);
    }

    function supportsInterface(bytes4 interfaceId) public pure returns (bool) {
        return
            interfaceId == 0x01ffc9a7 ||
            interfaceId == 0x80ac58cd ||
            interfaceId == 0x5b5e139f ||
            interfaceId == 0x2a55205a;
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function name() public pure returns (string memory) {
        return "Green Acres";
    }

    function symbol() public pure returns (string memory) {
        return "ACRE";
    }

    function tokensOfOwner(address ownerAddr) external view returns (uint256[] memory) {
        uint256 bal = _balances[ownerAddr];
        uint256[] memory tokens = new uint256[](bal);
        uint256 idx = 0;
        for (uint256 i = 1; i <= _totalMintedCount && idx < bal; i++) {
            if (_owners[i] == ownerAddr) {
                tokens[idx] = i;
                idx++;
            }
        }
        return tokens;
    }

    function _mint(address to, uint256 quantity) internal {
        if (to == address(0)) revert("TransferToZeroAddress");
        for (uint256 i = 0; i < quantity; ) {
            _totalMintedCount++;
            uint256 tokenId = _totalMintedCount;
            if (tokenId > MAX_SUPPLY) revert("MaxSupplyReached");
            if (_owners[tokenId] != address(0)) revert("AlreadyMinted");
            _owners[tokenId] = to;
            _balances[to]++;
            emit Transfer(address(0), to, tokenId);
            unchecked {
                ++i;
            }
        }
    }

    function _transfer(address from, address to, uint256 tokenId) internal {
        if (to == address(0)) revert("TransferToZeroAddress");
        address tokenOwner = ownerOf(tokenId);
        if (tokenOwner != from) revert("NotTokenOwner");
        delete _tokenApprovals[tokenId];
        _balances[from]--;
        _balances[to]++;
        _owners[tokenId] = to;
        emit Transfer(from, to, tokenId);
    }

    function _isApprovedOrOwner(address spender, uint256 tokenId) internal view returns (bool) {
        address tokenOwner = ownerOf(tokenId);
        return (spender == tokenOwner ||
            getApproved(tokenId) == spender ||
            isApprovedForAll(tokenOwner, spender));
    }

    function _maxAllowanceForPhase(Phase phase) private pure returns (uint256) {
        if (phase == Phase.Guaranteed) return GUARANTEED_MAX_ALLOWANCE;
        if (phase == Phase.FCFS) return FCFS_MAX_ALLOWANCE;
        if (phase == Phase.Extra) return EXTRA_MAX_ALLOWANCE;
        revert("InvalidPhase");
    }

    function _consumePaidSupply(uint256 quantity) private view {
        if (paidMinted + quantity > MAX_SUPPLY - reservedSupply) {
            revert("MaxSupplyReached");
        }
        if (_totalMintedCount + quantity > MAX_SUPPLY) {
            revert("MaxSupplyReached");
        }
    }

    function _recover(bytes32 hash, bytes calldata signature) internal pure returns (address) {
        if (signature.length != 65) revert("InvalidSignature");
        bytes32 r;
        bytes32 s;
        uint8 v;
        bytes memory sigBytes = signature;
        for (uint256 i = 0; i < 32; i++) {
            r |= bytes32(uint256(uint8(sigBytes[i])) << (248 - i * 8));
        }
        for (uint256 i = 0; i < 32; i++) {
            s |= bytes32(uint256(uint8(sigBytes[32 + i])) << (248 - i * 8));
        }
        v = uint8(sigBytes[64]);
        if (v < 27) v += 27;
        if (v != 27 && v != 28) revert("InvalidSignature");
        return address(0);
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