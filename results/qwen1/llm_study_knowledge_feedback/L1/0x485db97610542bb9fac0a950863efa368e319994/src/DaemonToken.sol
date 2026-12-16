import 'solana';

type Currency is address;
type BalanceDelta is int64;
type BeforeSwapDelta is int64;

struct PoolKey {
    Currency currency0;
    Currency currency1;
    uint24 fee;
    int24 tickSpacing;
    address hooks;
}

struct SwapParams {
    bool zeroForOne;
    int64 amountSpecified;
    uint160 sqrtPriceLimitX96;
}

@program_id("DaemonToken11111111111111111111111111111111")
contract DaemonToken {
    string public constant name = "DAEMONS";
    string public constant symbol = "DAEMON";
    uint8 public constant decimals = 18;
    uint64 public constant CONTRACT_REVISION = 5;

    uint64 public constant ENTITY_UNIT = 1_000_000_000_000_000_000;
    uint64 public constant TOTAL_SUPPLY = 6666 * ENTITY_UNIT;
    uint64 public constant MAX_ACTIVE_ARTIFACTS = 6666;
    uint64 public constant SANITIZE_COST = 4 * ENTITY_UNIT;
    uint64 public constant AURA_COST = 9 * ENTITY_UNIT;
    uint64 public constant ETHEREUM_MAINNET_CHAIN_ID = 1;
    uint64 public constant BASE_CHAIN_ID = 8453;

    uint64 public totalSupply;
    mapping(address => uint64) public balanceOf;
    mapping(address => mapping(address => uint64)) public allowance;

    address public owner;
    address public hook;
    bool public hookLocked;

    uint64 public activeArtifacts;
    uint64 public totalArtifactsAwakened;
    uint64 public totalArtifactsDormant;
    uint64 public totalSanitized;
    uint64 public totalAuras;

    mapping(address => uint64) public marketArtifacts;
    mapping(address => ArtifactState) public artifactState;

    struct ArtifactState {
        uint64 generation;
        uint64 lastMutationAt;
        uint64 awakened;
        uint64 dormant;
        uint64 corruption;
        uint64 aura;
        bytes32 seed;
    }

    event Transfer(address from, address to, uint64 value);
    event Approval(address accountOwner, address spender, uint64 value);
    event OwnershipTransferred(address previousOwner, address newOwner);
    event HookSet(address hook);
    event ArtifactAwakened(
        address host, uint64 artifacts, uint64 tokenAmount, uint64 corruption, bytes32 seed
    );
    event ArtifactDormant(
        address host, uint64 artifacts, uint64 tokenAmount, uint64 corruption, bytes32 seed
    );
    event ArtifactSanitized(address host, uint64 burnedAmount, bytes32 seed);
    event ArtifactAuraApplied(address host, uint64 burnedAmount, uint64 aura, bytes32 seed);

    @payer(payer)
    @space(65536)
    constructor(@mutableSigner payer, address initialSupplyReceiver, address initialOwner) {
        require(initialSupplyReceiver != address(0), "zero address");
        require(initialOwner != address(0), "zero address");

        owner = initialOwner;
        emit OwnershipTransferred(address(0), initialOwner);

        _mint(initialSupplyReceiver, TOTAL_SUPPLY);
    }

    function approve(@mutableSigner sender, address spender, uint64 value) external returns (bool) {
        allowance[sender.key][spender] = value;
        emit Approval(sender.key, spender, value);
        return true;
    }

    function transfer(@mutableSigner sender, address to, uint64 value) external returns (bool) {
        _transfer(sender.key, to, value);
        return true;
    }

    function transferFrom(@mutableSigner sender, address from, address to, uint64 value) external returns (bool) {
        uint64 allowed = allowance[from][sender.key];
        if (allowed != type(uint64).max) {
            require(allowed >= value, "insufficient allowance");
            unchecked {
                allowance[from][sender.key] = allowed - value;
            }
            emit Approval(from, sender.key, allowance[from][sender.key]);
        }

        _transfer(from, to, value);
        return true;
    }

    modifier onlyOwner(address caller) {
        require(caller == owner, "owner only");
        _;
    }

    modifier onlyHook(address caller) {
        require(caller == hook, "hook only");
        _;
    }

    function transferOwnership(@signer sender, address newOwner) external onlyOwner(sender.key) {
        require(newOwner != address(0), "zero address");
        emit OwnershipTransferred(owner, newOwner);
        owner = newOwner;
    }

    function renounceOwnership(@signer sender) external onlyOwner(sender.key) {
        emit OwnershipTransferred(owner, address(0));
        owner = address(0);
    }

    function setHook(@signer sender, address newHook) external onlyOwner(sender.key) {
        require(!hookLocked, "hook already set");
        require(newHook != address(0), "zero address");

        hook = newHook;
        hookLocked = true;

        emit HookSet(newHook);
    }

    function recordMarketBuy(@signer sender, address host, uint64 artifacts, uint64 tokenAmount, bytes32 entropy)
        external
        onlyHook(sender.key)
        returns (bytes32 seed)
    {
        require(host != address(0), "zero address");
        if (artifacts == 0 && tokenAmount == 0) return artifactState[host].seed;

        if (artifacts != 0) {
            uint64 requestedActive = activeArtifacts + artifacts;
            require(requestedActive <= MAX_ACTIVE_ARTIFACTS, "cap exceeded");
            marketArtifacts[host] += artifacts;
            activeArtifacts = requestedActive;
            totalArtifactsAwakened += artifacts;
        }

        ArtifactState storage state = artifactState[host];
        seed = _nextSeed(host, true, artifacts, tokenAmount, entropy);

        uint64 mutationWeight = artifacts == 0 ? 1 : artifacts;
        state.generation += mutationWeight;
        state.lastMutationAt = uint64(block.timestamp);
        state.awakened += artifacts;
        state.corruption = _corrupt(state.corruption, mutationWeight, true);
        state.seed = seed;

        emit ArtifactAwakened(host, artifacts, tokenAmount, state.corruption, seed);
    }

    function recordMarketSell(@signer sender, address host, uint64 artifacts, uint64 tokenAmount, bytes32 entropy)
        external
        onlyHook(sender.key)
        returns (bytes32 seed)
    {
        require(host != address(0), "zero address");
        if (artifacts == 0 && tokenAmount == 0) return artifactState[host].seed;

        if (artifacts != 0) {
            uint64 available = marketArtifacts[host];
            require(available >= artifacts, "insufficient market artifacts");

            unchecked {
                marketArtifacts[host] = available - artifacts;
                activeArtifacts -= artifacts;
            }
            totalArtifactsDormant += artifacts;
        }

        ArtifactState storage state = artifactState[host];
        seed = _nextSeed(host, false, artifacts, tokenAmount, entropy);

        uint64 mutationWeight = artifacts == 0 ? 1 : artifacts;
        state.generation += mutationWeight;
        state.lastMutationAt = uint64(block.timestamp);
        state.dormant += artifacts;
        state.corruption = _corrupt(state.corruption, mutationWeight, false);
        state.seed = seed;

        emit ArtifactDormant(host, artifacts, tokenAmount, state.corruption, seed);
    }

    function sanitize(@mutableSigner sender) external returns (bytes32 seed) {
        _burn(sender.key, SANITIZE_COST);

        ArtifactState storage state = artifactState[sender.key];
        seed = keccak256(abi.encodePacked(state.seed, sender.key, "SANITIZE", uint64(block.timestamp)));
        state.corruption = 0;
        state.lastMutationAt = uint64(block.timestamp);
        state.generation++;
        state.seed = seed;
        totalSanitized++;

        emit ArtifactSanitized(sender.key, SANITIZE_COST, seed);
    }

    function applyAura(@mutableSigner sender) external returns (bytes32 seed) {
        _burn(sender.key, AURA_COST);

        ArtifactState storage state = artifactState[sender.key];
        seed = keccak256(abi.encodePacked(state.seed, sender.key, "AURA", uint64(block.timestamp)));
        state.aura++;
        state.corruption = _corrupt(state.corruption, 9, true);
        state.lastMutationAt = uint64(block.timestamp);
        state.generation++;
        state.seed = seed;
        totalAuras++;

        emit ArtifactAuraApplied(sender.key, AURA_COST, state.aura, seed);
    }

    function artifactCount(address host) external view returns (uint64) {
        return balanceOf[host] / ENTITY_UNIT;
    }

    function getArtifactState(address host) external view returns (ArtifactState memory) {
        return artifactState[host];
    }

    function deriveArtifactTraits(address host, uint64 index) public view returns (uint64 packedTraits) {
        ArtifactState storage state = artifactState[host];
        bytes32 seed = keccak256(abi.encodePacked(host, index, state.seed, balanceOf[host], activeArtifacts));
        uint64 hash = uint64(uint256(seed));

        packedTraits |= (hash % 16) << 0;
        packedTraits |= ((hash >> 8) % 16) << 8;
        packedTraits |= ((hash >> 16) % 16) << 16;
        packedTraits |= ((hash >> 24) % 24) << 24;
        packedTraits |= (state.corruption % 256) << 32;
        packedTraits |= (state.aura % 16) << 40;
    }

    function _nextSeed(address host, bool buy, uint64 artifacts, uint64 tokenAmount, bytes32 entropy)
        internal
        view
        returns (bytes32)
    {
        return keccak256(
            abi.encodePacked(
                artifactState[host].seed,
                host,
                buy,
                artifacts,
                tokenAmount,
                entropy,
                uint64(block.timestamp),
                activeArtifacts
            )
        );
    }

    function _corrupt(uint64 current, uint64 artifacts, bool buy) internal pure returns (uint64) {
        uint64 delta = artifacts * (buy ? 13 : 7);
        return buy ? (current + delta) % 1000 : current > delta ? current - delta : 0;
    }

    function _transfer(address from, address to, uint64 value) internal {
        require(to != address(0), "zero address");

        uint64 fromBalance = balanceOf[from];
        require(fromBalance >= value, "insufficient balance");

        unchecked {
            balanceOf[from] = fromBalance - value;
            balanceOf[to] += value;
        }

        emit Transfer(from, to, value);
    }

    function _mint(address to, uint64 value) internal {
        totalSupply += value;
        unchecked {
            balanceOf[to] += value;
        }
        emit Transfer(address(0), to, value);
    }

    function _burn(address from, uint64 value) internal {
        uint64 fromBalance = balanceOf[from];
        require(fromBalance >= value, "insufficient balance");

        unchecked {
            balanceOf[from] = fromBalance - value;
            totalSupply -= value;
        }
        emit Transfer(from, address(0), value);
    }
}