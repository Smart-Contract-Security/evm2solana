import "solana";

@program_id("ArtCo11ectionProgram1111111111111111111111111")
contract ArtCollection {
    uint64 private MAX_SUPPLY;

    address public royaltyReceiver;
    address public minter;
    address public metadataContract;
    address public contractOwner;

    uint64 public royaltyFraction;
    uint64 public royaltyDenominator = 100;
    uint64 public totalSupply;

    string public baseURI;

    event MetadataUpdate(uint64 tokenId);
    event BatchMetadataUpdate(uint64 fromTokenId, uint64 toTokenId);
    event Transfer(address from, address to, uint64 tokenId);
    event Approval(address owner, address approved, uint64 tokenId);
    event OwnershipTransferred(address previousOwner, address newOwner);

    mapping(uint64 => address) private _owners;
    mapping(address => uint64) private _balances;
    mapping(uint64 => address) private _tokenApprovals;
    mapping(address => mapping(address => bool)) private _operatorApprovals;

    string public name;
    string public symbol;

    @payer(payer)
    @space(1024)
    constructor(
        string memory name_,
        string memory symbol_,
        string memory baseURI_,
        uint64 maxSupply,
        address royaltyReceiver_,
        uint64 royaltyPercent
    ) {
        require(maxSupply > 0, "Max supply must not be zero");
        require(royaltyReceiver_ != address(0), "Royalty receiver must not be the zero address");
        require(royaltyPercent <= 100, "Royalty fraction must not be greater than 100%");

        name = name_;
        symbol = symbol_;
        MAX_SUPPLY = maxSupply;
        baseURI = baseURI_;
        royaltyReceiver = royaltyReceiver_;
        royaltyFraction = royaltyPercent;
        contractOwner = tx.accounts.payer.key;
    }

    modifier onlyMinter() {
        require(tx.accounts.payer.key == minter, "Only minter");
        _;
    }

    modifier onlyOwner() {
        require(tx.accounts.payer.key == contractOwner, "Only owner");
        _;
    }

    function owner() public view returns (address) {
        return contractOwner;
    }

    function transferOwnership(address newOwner) public onlyOwner {
        require(newOwner != address(0), "New owner is zero address");
        emit OwnershipTransferred(contractOwner, newOwner);
        contractOwner = newOwner;
    }

    function balanceOf(address account) public view returns (uint64) {
        require(account != address(0), "Balance query for zero address");
        return _balances[account];
    }

    function ownerOf(uint64 tokenId) public view returns (address) {
        address tokenOwner = _owners[tokenId];
        require(tokenOwner != address(0), "Owner query for nonexistent token");
        return tokenOwner;
    }

    function approve(address to, uint64 tokenId) public {
        address tokenOwner = ownerOf(tokenId);
        require(to != tokenOwner, "Approval to current owner");
        require(
            tx.accounts.payer.key == tokenOwner || _operatorApprovals[tokenOwner][tx.accounts.payer.key],
            "Not authorized"
        );
        _tokenApprovals[tokenId] = to;
        emit Approval(tokenOwner, to, tokenId);
    }

    function getApproved(uint64 tokenId) public view returns (address) {
        require(_owners[tokenId] != address(0), "Nonexistent token");
        return _tokenApprovals[tokenId];
    }

    function setApprovalForAll(address operator, bool approved) public {
        require(operator != tx.accounts.payer.key, "Approve to caller");
        _operatorApprovals[tx.accounts.payer.key][operator] = approved;
    }

    function isApprovedForAll(address account, address operator) public view returns (bool) {
        return _operatorApprovals[account][operator];
    }

    function transferFrom(address from, address to, uint64 tokenId) public {
        require(_isApprovedOrOwner(tx.accounts.payer.key, tokenId), "Not authorized");
        _transfer(from, to, tokenId);
    }

    function safeTransferFrom(address from, address to, uint64 tokenId) public {
        transferFrom(from, to, tokenId);
    }

    function _isApprovedOrOwner(address spender, uint64 tokenId) internal view returns (bool) {
        address tokenOwner = ownerOf(tokenId);
        return (spender == tokenOwner || getApproved(tokenId) == spender || isApprovedForAll(tokenOwner, spender));
    }

    function _mint(address to, uint64 tokenId) internal {
        require(to != address(0), "Mint to zero address");
        require(_owners[tokenId] == address(0), "Token already minted");
        _balances[to] += 1;
        _owners[tokenId] = to;
        emit Transfer(address(0), to, tokenId);
    }

    function _transfer(address from, address to, uint64 tokenId) internal {
        require(ownerOf(tokenId) == from, "Transfer from incorrect owner");
        require(to != address(0), "Transfer to zero address");
        delete _tokenApprovals[tokenId];
        _balances[from] -= 1;
        _balances[to] += 1;
        _owners[tokenId] = to;
        emit Transfer(from, to, tokenId);
    }

    function _requireOwned(uint64 tokenId) internal view {
        require(_owners[tokenId] != address(0), "Nonexistent token");
    }

    @account(to)
    function mint(address to, uint64 tokenId) external onlyMinter {
        require(tokenId > 0 && tokenId <= MAX_SUPPLY, "Invalid token ID");
        _mint(to, tokenId);
        totalSupply++;
    }

    @account(to)
    function mintRange(address to, uint64 idStart, uint64 idEnd) external onlyMinter {
        require(idStart > 0 && idEnd <= MAX_SUPPLY, "Invalid token range");
        require(idStart <= idEnd, "Start ID must be less than or equal to end ID");

        for (uint64 tokenId = idStart; tokenId <= idEnd; tokenId++) {
            mint(to, tokenId);
        }
    }

    function setMinter(address minter_) external onlyOwner {
        minter = minter_;
    }

    function setRoyaltyReceiver(address royaltyReceiver_) external onlyOwner {
        require(royaltyReceiver_ != address(0), "Royalty receiver must not be the zero address");
        royaltyReceiver = royaltyReceiver_;
    }

    function setRoyaltyFraction(uint64 royaltyFraction_, uint64 royaltyDenominator_) external onlyOwner {
        require(royaltyDenominator_ != 0, "Royalty denominator must not be zero");
        require(royaltyFraction_ <= royaltyDenominator_, "Royalty fraction must not be greater than 100%");
        royaltyFraction = royaltyFraction_;
        royaltyDenominator = royaltyDenominator_;
    }

    function updateBaseURI(string calldata baseURI_) external onlyOwner {
        require(bytes(baseURI_).length > 0, "New base URI must be provided");
        baseURI = baseURI_;
        metadataContract = address(0);
        emit BatchMetadataUpdate(1, MAX_SUPPLY);
    }

    function delegateTokenURIs(address delegate) external onlyOwner {
        require(delegate != address(0), "New metadata delegate must not be the zero address");
        baseURI = "";
        metadataContract = delegate;
        emit BatchMetadataUpdate(1, MAX_SUPPLY);
    }

    function tokenURI(uint64 tokenId) public view returns (string memory) {
        _requireOwned(tokenId);

        if (bytes(baseURI).length > 0) {
            return string(abi.encodePacked(baseURI, _toString(tokenId), ".json"));
        }

        if (metadataContract != address(0)) {
            return baseURI;
        }

        revert("tokenURI not configured");
    }

    function _toString(uint64 value) internal pure returns (string memory) {
        if (value == 0) {
            return "0";
        }
        uint64 temp = value;
        uint64 digits;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(digits);
        while (value != 0) {
            digits -= 1;
            buffer[digits] = bytes1(uint8(48 + uint64(value % 10)));
            value /= 10;
        }
        return string(buffer);
    }

    function royaltyInfo(uint64, uint64 salePrice) external view returns (address receiver, uint64 royaltyAmount) {
        receiver = royaltyReceiver;
        uint128 result = (uint128(salePrice) * uint128(royaltyFraction) + uint128(royaltyDenominator) - 1) / uint128(royaltyDenominator);
        royaltyAmount = uint64(result);
    }

    function supportsInterface(bytes4 interfaceId) public pure returns (bool) {
        return
            interfaceId == 0x80ac58cd ||
            interfaceId == 0x5b5e139f ||
            interfaceId == 0x2a55205a ||
            interfaceId == 0x49064906 ||
            interfaceId == 0x7f5828d0 ||
            interfaceId == 0x01ffc9a7;
    }
}