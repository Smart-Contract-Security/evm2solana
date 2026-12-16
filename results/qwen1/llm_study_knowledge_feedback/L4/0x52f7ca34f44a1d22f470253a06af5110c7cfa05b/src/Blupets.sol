import 'solana';

@program_id("B1upetsXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX")
contract Blupets {
    uint64 public constant BLUPETS_MAX_SUPPLY = 8192;
    bytes4 internal constant ERC4906_INTERFACE_ID = 0x49064906;
    uint64 public constant MAX_BATCH_TRANSFER = 50;

    address public renderer;
    address public owner;
    uint64 public maxSupply;

    struct TokenState {
        uint64 level;
        uint64 experience;
    }

    mapping(uint64 => TokenState) private _states;
    mapping(address => bool) public isEngine;
    mapping(address => bool) public metadataUpdaters;
    mapping(uint64 => bool) public isTokenLocked;
    mapping(uint64 => address) public tokenLockEngine;
    mapping(uint64 => bool) private _engineBurning;
    mapping(uint64 => address) private _owners;
    mapping(address => uint64) private _balances;
    uint64 private _currentIndex;

    event EngineUpdated(address engine, bool allowed);
    event RendererUpdated(address rendererAddr);
    event MetadataUpdaterUpdated(address updater, bool allowed);
    event MetadataUpdate(uint64 tokenId);
    event BatchMetadataUpdate(uint64 fromTokenId, uint64 toTokenId);
    event Transfer(address from, address to, uint64 tokenId);

    @payer(payerAccount)
    @space(10240)
    constructor(string name_, string symbol_, address admin, address renderer_, @mutableSigner AccountMeta payerAccount) {
        if (bytes(name_).length == 0 || bytes(symbol_).length == 0) revert();
        if (admin == address(0)) revert();
        owner = admin;
        maxSupply = BLUPETS_MAX_SUPPLY;
        _setRenderer(renderer_);
    }

    function tokenState(uint64 tokenId) external view returns (TokenState memory) {
        if (_owners[tokenId] == address(0)) revert();
        return _states[tokenId];
    }

    function ownerOf(uint64 tokenId) public view returns (address) {
        address tokenOwner = _owners[tokenId];
        if (tokenOwner == address(0)) revert();
        return tokenOwner;
    }

    function tokenURI(uint64 tokenId, @account AccountMeta rendererAccount) public view returns (string memory) {
        ownerOf(tokenId);
        if (renderer == address(0)) revert();
        return IBlupetsRenderer(renderer).tokenURI{accounts: [rendererAccount]}(tokenId);
    }

    function setEngine(address engine, bool allowed, @signer AccountMeta signerAccount) external {
        if (signerAccount.key != owner) revert();
        isEngine[engine] = allowed;
        emit EngineUpdated(engine, allowed);
    }

    function setRenderer(address renderer_, @signer AccountMeta signerAccount) external {
        if (signerAccount.key != owner) revert();
        _setRenderer(renderer_);
        emit BatchMetadataUpdate(1, BLUPETS_MAX_SUPPLY);
    }

    function setMetadataUpdater(address updater, bool allowed, @signer AccountMeta signerAccount) external {
        if (signerAccount.key != owner) revert();
        metadataUpdaters[updater] = allowed;
        emit MetadataUpdaterUpdated(updater, allowed);
    }

    function lockToken(uint64 tokenId, @signer AccountMeta signerAccount) external {
        if (!isEngine[signerAccount.key]) revert();
        ownerOf(tokenId);
        if (tokenLockEngine[tokenId] != address(0)) revert();
        isTokenLocked[tokenId] = true;
        tokenLockEngine[tokenId] = signerAccount.key;
    }

    function unlockToken(uint64 tokenId, @signer AccountMeta signerAccount) external {
        if (!isEngine[signerAccount.key]) revert();
        ownerOf(tokenId);
        if (tokenLockEngine[tokenId] != signerAccount.key) revert();
        isTokenLocked[tokenId] = false;
        delete tokenLockEngine[tokenId];
    }

    function evolve(uint64 tokenId, TokenState calldata nextState, @signer AccountMeta signerAccount) external {
        if (!isEngine[signerAccount.key]) revert();
        ownerOf(tokenId);
        if (tokenLockEngine[tokenId] != signerAccount.key) revert();
        _states[tokenId] = nextState;
        isTokenLocked[tokenId] = false;
        delete tokenLockEngine[tokenId];
        emit MetadataUpdate(tokenId);
    }

    function burnForMerge(uint64 tokenId, @signer AccountMeta signerAccount) external {
        if (!isEngine[signerAccount.key]) revert();
        ownerOf(tokenId);
        if (tokenLockEngine[tokenId] != signerAccount.key) revert();
        _engineBurning[tokenId] = true;
        _burn(tokenId);
        _engineBurning[tokenId] = false;
        delete isTokenLocked[tokenId];
        delete tokenLockEngine[tokenId];
        delete _states[tokenId];
    }

    function notifyMetadataUpdate(uint64 tokenId, @signer AccountMeta signerAccount) external {
        if (!isEngine[signerAccount.key] && !metadataUpdaters[signerAccount.key] && signerAccount.key != owner) {
            revert();
        }
        ownerOf(tokenId);
        emit MetadataUpdate(tokenId);
    }

    function notifyBatchMetadataUpdate(uint64 fromTokenId, uint64 toTokenId, @signer AccountMeta signerAccount) external {
        if (!isEngine[signerAccount.key] && !metadataUpdaters[signerAccount.key] && signerAccount.key != owner) {
            revert();
        }
        if (fromTokenId == 0 || fromTokenId > toTokenId || toTokenId > BLUPETS_MAX_SUPPLY) {
            revert();
        }
        emit BatchMetadataUpdate(fromTokenId, toTokenId);
    }

    function batchTransferFrom(address from, address to, uint64[] calldata tokenIds, @signer AccountMeta signerAccount) external {
        uint64 count = uint64(tokenIds.length);
        if (count == 0 || count > MAX_BATCH_TRANSFER) revert();

        for (uint64 i = 0; i < count; i++) {
            transferFrom(from, to, tokenIds[i], signerAccount);
        }
    }

    function safeBatchTransferFrom(address from, address to, uint64[] calldata tokenIds, @signer AccountMeta signerAccount) external {
        safeBatchTransferFrom(from, to, tokenIds, "", signerAccount);
    }

    function safeBatchTransferFrom(address from, address to, uint64[] calldata tokenIds, bytes memory data, @signer AccountMeta signerAccount) public {
        uint64 count = uint64(tokenIds.length);
        if (count == 0 || count > MAX_BATCH_TRANSFER) revert();

        for (uint64 i = 0; i < count; i++) {
            safeTransferFrom(from, to, tokenIds[i], data, signerAccount);
        }
    }

    function transferFrom(address from, address to, uint64 tokenId, @signer AccountMeta signerAccount) public {
        if (ownerOf(tokenId) != from) revert();
        if (to == address(0)) revert();
        address caller = signerAccount.key;
        if (caller != from && !isEngine[caller]) revert();
        _beforeTokenTransfers(from, to, tokenId, 1);
        _balances[from] -= 1;
        _balances[to] += 1;
        _owners[tokenId] = to;
        emit Transfer(from, to, tokenId);
    }

    function safeTransferFrom(address from, address to, uint64 tokenId, bytes memory data, @signer AccountMeta signerAccount) public {
        transferFrom(from, to, tokenId, signerAccount);
    }

    function supportsInterface(bytes4 interfaceId) public pure returns (bool) {
        return interfaceId == ERC4906_INTERFACE_ID;
    }

    function _beforeTokenTransfers(address from, address to, uint64 startTokenId, uint64 quantity) internal {
        if (from == address(0)) return;

        for (uint64 i = 0; i < quantity; i++) {
            uint64 tokenId = startTokenId + i;
            if (isTokenLocked[tokenId] && !_engineBurning[tokenId]) revert();
        }
    }

    function _burn(uint64 tokenId) internal {
        address tokenOwner = ownerOf(tokenId);
        _beforeTokenTransfers(tokenOwner, address(0), tokenId, 1);
        _balances[tokenOwner] -= 1;
        delete _owners[tokenId];
        emit Transfer(tokenOwner, address(0), tokenId);
    }

    function _setRenderer(address renderer_) internal {
        if (renderer_ == address(0)) revert();
        renderer = renderer_;
        emit RendererUpdated(renderer_);
    }
}