// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.0;

error ArrayLengthMismatch();
error DeadlineExpired();
error InvalidAddress();
error InvalidPhase();
error InvalidMintPrice();
error InvalidQuantity();
error InvalidReserveSupply();
error InvalidSignature();
error MaxAllowanceReached();
error MaxSupplyReached();
error PhaseNotActive();
error TradingLocked();
error TradingAlreadyOpen();
error WithdrawalFailed();
error WrongEtherAmount();
error NotOwner();
error InsufficientBalance();
error TokenDoesNotExist();
error TransferToZeroAddress();
error ApprovalToCurrentOwner();
error NotTokenOwnerOrApproved();

contract GreenAcres {
    enum Phase {
        Closed,
        Guaranteed,
        FCFS,
        Extra,
        Public
    }

    uint256 public constant MAX_SUPPLY = 4_000;
    uint256 public constant INITIAL_MINT_PRICE = 19_000_000_000_000_000;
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
    uint256 private _totalMintedCount;
    string public name;
    string public symbol;

    mapping(uint256 => address) private _owners;
    mapping(address => uint256) private _balances;
    mapping(uint256 => address) private _tokenApprovals;
    mapping(address => mapping(address => bool)) private _operatorApprovals;

    address public royaltyReceiver;
    uint96 public royaltyFeeNumerator;
    uint96 public constant ROYALTY_FEE_DENOMINATOR = 10000;

    bytes32 private _hashedName;
    bytes32 private _hashedVersion;
    bytes32 private constant TYPE_HASH =
        keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)");

    event Transfer(address indexed from, address indexed to, uint256 indexed tokenId);
    event Approval(address indexed owner, address indexed approved, uint256 indexed tokenId);
    event ApprovalForAll(address indexed owner, address indexed operator, bool approved);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    modifier onlyOwner() {
        if (msg.sender != _owner) revert NotOwner();
        _;
    }

    constructor(
        address deployer,
        address initialSigner,
        string memory baseUri
    ) {
        if (deployer == address(0) || initialSigner == address(0)) {
            revert InvalidAddress();
        }

        name = "Green Acres";
        symbol = "ACRE";
        signer = initialSigner;
        _tokenBaseUri = baseUri;
        _owner = deployer;
        royaltyReceiver = deployer;
        royaltyFeeNumerator = 590;
        _hashedName = keccak256(bytes("Green Acres"));
        _hashedVersion = keccak256(bytes("1"));
        reserveMinted = 1;
        _mint(deployer, 1);
        emit OwnershipTransferred(address(0), deployer);
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function _transferOwnership(address newOwner) internal {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }

    function totalSupply() public view returns (uint256) {
        return _totalMintedCount;
    }

    function balanceOf(address account) public view returns (uint256) {
        if (account == address(0)) revert InvalidAddress();
        return _balances[account];
    }

    function ownerOf(uint256 tokenId) public view returns (address) {
        address tokenOwner = _owners[tokenId];
        if (tokenOwner == address(0)) revert TokenDoesNotExist();
        return tokenOwner;
    }

    function _baseURI() internal view returns (string memory) {
        return _tokenBaseUri;
    }

    function tokenURI(uint256 tokenId) public view returns (string memory) {
        if (_owners[tokenId] == address(0)) revert TokenDoesNotExist();
        string memory base = _baseURI();
        if (bytes(base).length == 0) return "";
        return string(abi.encodePacked(base, _toString(tokenId)));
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

    function approve(address to, uint256 tokenId) public payable {
        if (!tradingOpen) revert TradingLocked();
        address tokenOwner = ownerOf(tokenId);
        if (to == tokenOwner) revert ApprovalToCurrentOwner();
        if (msg.sender != tokenOwner && !isApprovedForAll(tokenOwner, msg.sender)) {
            revert NotTokenOwnerOrApproved();
        }
        _tokenApprovals[tokenId] = to;
        emit Approval(tokenOwner, to, tokenId);
    }

    function getApproved(uint256 tokenId) public view returns (address) {
        if (_owners[tokenId] == address(0)) revert TokenDoesNotExist();
        return _tokenApprovals[tokenId];
    }

    function setApprovalForAll(address operator, bool approved) public {
        if (!tradingOpen) revert TradingLocked();
        if (operator == msg.sender) revert InvalidAddress();
        _operatorApprovals[msg.sender][operator] = approved;
        emit ApprovalForAll(msg.sender, operator, approved);
    }

    function isApprovedForAll(address tokenOwner, address operator) public view returns (bool) {
        return _operatorApprovals[tokenOwner][operator];
    }

    function transferFrom(address from, address to, uint256 tokenId) public payable {
        if (!tradingOpen) revert TradingLocked();
        if (!_isApprovedOrOwner(msg.sender, tokenId)) revert NotTokenOwnerOrApproved();
        _transfer(from, to, tokenId);
    }

    function safeTransferFrom(address from, address to, uint256 tokenId) public payable {
        transferFrom(from, to, tokenId);
    }

    function safeTransferFrom(address from, address to, uint256 tokenId, bytes memory data) public payable {
        transferFrom(from, to, tokenId);
    }

    function _isApprovedOrOwner(address spender, uint256 tokenId) internal view returns (bool) {
        address tokenOwner = ownerOf(tokenId);
        return (spender == tokenOwner || getApproved(tokenId) == spender || isApprovedForAll(tokenOwner, spender));
    }

    function _transfer(address from, address to, uint256 tokenId) internal {
        if (ownerOf(tokenId) != from) revert NotTokenOwnerOrApproved();
        if (to == address(0)) revert TransferToZeroAddress();
        _beforeTokenTransfers(from, to, tokenId, 1);
        delete _tokenApprovals[tokenId];
        _balances[from] -= 1;
        _balances[to] += 1;
        _owners[tokenId] = to;
        emit Transfer(from, to, tokenId);
        _afterTokenTransfers(from, to, tokenId, 1);
    }

    function _mint(address to, uint256 quantity) internal {
        if (to == address(0)) revert TransferToZeroAddress();
        uint256 startTokenId = _totalMintedCount + 1;
        _beforeTokenTransfers(address(0), to, startTokenId, quantity);
        _balances[to] += quantity;
        for (uint256 i = 0; i < quantity; ) {
            _totalMintedCount += 1;
            _owners[_totalMintedCount] = to;
            emit Transfer(address(0), to, _totalMintedCount);
            unchecked { ++i; }
        }
        _afterTokenTransfers(address(0), to, startTokenId, quantity);
    }

    function _beforeTokenTransfers(address from, address to, uint256 startTokenId, uint256 quantity) internal virtual {
        if (!tradingOpen && from != address(0) && to != address(0)) {
            revert TradingLocked();
        }
    }

    function _afterTokenTransfers(address from, address to, uint256 startTokenId, uint256 quantity) internal virtual {}

    function supportsInterface(bytes4 interfaceId) public view virtual returns (bool) {
        return
            interfaceId == 0x01ffc9a7 ||
            interfaceId == 0x80ac58cd ||
            interfaceId == 0x5b5e139f ||
            interfaceId == 0x2a55205a;
    }

    function royaltyInfo(uint256 tokenId, uint256 salePrice) external view returns (address receiver, uint256 royaltyAmount) {
        receiver = royaltyReceiver;
        royaltyAmount = (salePrice * uint256(royaltyFeeNumerator)) / uint256(ROYALTY_FEE_DENOMINATOR);
    }

    function _setDefaultRoyalty(address receiver, uint96 feeNumerator) internal {
        royaltyReceiver = receiver;
        royaltyFeeNumerator = feeNumerator;
    }

    function _domainSeparatorV4() internal view returns (bytes32) {
        return keccak256(abi.encode(TYPE_HASH, _hashedName, _hashedVersion, block.chainid, address(this)));
    }

    function _hashTypedDataV4(bytes32 structHash) internal view returns (bytes32) {
        return keccak256(abi.encodePacked("\x19\x01", _domainSeparatorV4(), structHash));
    }

    function _ecRecover(bytes32 digest, bytes memory signature) internal pure returns (address) {
        if (signature.length != 65) revert InvalidSignature();
        bytes32 r;
        bytes32 s;
        uint8 v;
        assembly {
            r := mload(add(signature, 32))
            s := mload(add(signature, 64))
            v := byte(0, mload(add(signature, 96)))
        }
        if (v < 27) v += 27;
        if (v != 27 && v != 28) revert InvalidSignature();
        address recovered = ecrecover(digest, v, r, s);
        if (recovered == address(0)) revert InvalidSignature();
        return recovered;
    }

    function mintAllowlist(
        Phase phase,
        uint256 allowance,
        uint256 quantity,
        uint256 deadline,
        bytes calldata signature
    ) external payable {
        if (phase == Phase.Closed || phase == Phase.Public) revert InvalidPhase();
        if (phase != activePhase) revert PhaseNotActive();
        if (quantity == 0) revert InvalidQuantity();
        if (block.timestamp > deadline) revert DeadlineExpired();
        if (msg.value != quantity * mintPrice) revert WrongEtherAmount();

        uint256 maxAllowance = _maxAllowanceForPhase(phase);
        if (allowance == 0 || allowance > maxAllowance) revert InvalidQuantity();

        bytes32 digest = _hashTypedDataV4(
            keccak256(
                abi.encode(
                    ALLOWLIST_MINT_TYPEHASH,
                    msg.sender,
                    uint8(phase),
                    allowance,
                    deadline
                )
            )
        );
        address recovered = _ecRecover(digest, signature);
        if (recovered != signer) revert InvalidSignature();

        uint256 minted = allowlistMinted[msg.sender][phase];
        if (minted + quantity > allowance) revert MaxAllowanceReached();

        _consumePaidSupply(quantity);
        allowlistMinted[msg.sender][phase] = minted + quantity;
        paidMinted += quantity;
        _mint(msg.sender, quantity);
    }

    function mintPublic(uint256 quantity) external payable {
        if (activePhase != Phase.Public) revert PhaseNotActive();
        if (quantity == 0) revert InvalidQuantity();
        if (msg.value != quantity * mintPrice) revert WrongEtherAmount();

        uint256 minted = publicMinted[msg.sender];
        if (minted + quantity > PUBLIC_MAX_PER_WALLET) {
            revert MaxAllowanceReached();
        }

        _consumePaidSupply(quantity);
        publicMinted[msg.sender] = minted + quantity;
        paidMinted += quantity;
        _mint(msg.sender, quantity);
    }

    function batchAirdrop(
        address[] calldata recipients,
        uint256[] calldata quantities
    ) external onlyOwner {
        if (recipients.length != quantities.length) revert ArrayLengthMismatch();
        if (recipients.length == 0) revert InvalidQuantity();

        uint256 totalQuantity;
        for (uint256 i = 0; i < recipients.length; ) {
            if (recipients[i] == address(0)) revert InvalidAddress();
            if (quantities[i] == 0) revert InvalidQuantity();
            totalQuantity += quantities[i];
            unchecked { ++i; }
        }

        if (reserveMinted + totalQuantity > reservedSupply) {
            revert MaxSupplyReached();
        }
        if (_totalMintedCount + totalQuantity > MAX_SUPPLY) {
            revert MaxSupplyReached();
        }

        reserveMinted += totalQuantity;
        for (uint256 i = 0; i < recipients.length; ) {
            _mint(recipients[i], quantities[i]);
            unchecked { ++i; }
        }
    }

    function enableTrading() external onlyOwner {
        if (tradingOpen) revert TradingAlreadyOpen();
        tradingOpen = true;
    }

    function setSigner(address newSigner) external onlyOwner {
        if (newSigner == address(0)) revert InvalidAddress();
        signer = newSigner;
    }

    function setBaseURI(string calldata newBaseUri) external onlyOwner {
        _tokenBaseUri = newBaseUri;
    }

    function setMintPrice(uint256 newMintPrice) external onlyOwner {
        if (newMintPrice == 0) revert InvalidMintPrice();
        mintPrice = newMintPrice;
    }

    function setReservedSupply(uint256 newReservedSupply) external onlyOwner {
        if (
            newReservedSupply < reserveMinted ||
            paidMinted > MAX_SUPPLY - newReservedSupply
        ) {
            revert InvalidReserveSupply();
        }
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
        uint256 bal = address(this).balance;
        if (bal == 0) revert WithdrawalFailed();
        (bool success, ) = payable(owner()).call{value: bal}("");
        if (!success) revert WithdrawalFailed();
    }

    function _maxAllowanceForPhase(Phase phase) private pure returns (uint256) {
        if (phase == Phase.Guaranteed) return GUARANTEED_MAX_ALLOWANCE;
        if (phase == Phase.FCFS) return FCFS_MAX_ALLOWANCE;
        if (phase == Phase.Extra) return EXTRA_MAX_ALLOWANCE;
        revert InvalidPhase();
    }

    function _consumePaidSupply(uint256 quantity) private view {
        if (paidMinted + quantity > MAX_SUPPLY - reservedSupply) {
            revert MaxSupplyReached();
        }
        if (_totalMintedCount + quantity > MAX_SUPPLY) {
            revert MaxSupplyReached();
        }
    }
}