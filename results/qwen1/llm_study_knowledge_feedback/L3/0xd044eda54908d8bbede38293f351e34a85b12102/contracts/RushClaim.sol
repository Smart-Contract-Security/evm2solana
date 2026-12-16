import 'solana';

@program_id("RushC1aimProgram111111111111111111111111111")
contract RushClaim {
    uint64 public constant TAU_SECONDS         = 36 hours;
    uint64 public constant E4                  = 10_000;
    uint64 public constant MIN_CLAIM_DURATION  = 96 hours;

    uint64 public constant K_NFT_1_E4 = 10_000;
    uint64 public constant K_NFT_2_E4 = 20_000;
    uint64 public constant K_NFT_3_E4 = 35_000;

    address public rush;
    address public gateCoin;
    address public burnContract;
    address public owner;

    bool    public phaseOpen;
    uint64  public phaseStart;
    uint64  public phaseEnd;

    struct ClaimRecord {
        uint64 sCredited;
        uint64 claimed;
        uint64 lastClaimAt;
    }
    mapping(address => ClaimRecord) public records;

    uint64 public totalCredited;
    uint64 public totalClaimed;

    event PhaseOpened(uint64 start, uint64 end);
    event PhaseClosedEvent(uint64 timestamp, uint64 remainder);
    event SpinCredited(address user, uint64 amount, uint64 totalCredited);
    event Claimed(
        address user,
        uint64 amount,
        uint64 cumulativeClaimed,
        uint64 wRemaining,
        uint64 kTotalE4
    );

    @payer(payer)
    constructor(address _rush, address _gateCoin, address _burn) {
        rush         = _rush;
        gateCoin     = _gateCoin;
        burnContract = _burn;
        owner        = tx.accounts.payer.key;
    }

    modifier onlyOwner() {
        require(tx.accounts.payer.key == owner);
        _;
    }

    function openPhase(uint64 endTimestamp) external onlyOwner {
        require(!phaseOpen);
        require(endTimestamp >= block.timestamp + MIN_CLAIM_DURATION);
        phaseOpen   = true;
        phaseStart  = uint64(block.timestamp);
        phaseEnd    = endTimestamp;
        emit PhaseOpened(phaseStart, endTimestamp);
    }

    @account({name: "rushToken", desc: "Rush token account"})
    function closePhase() external {
        require(phaseOpen);
        require(block.timestamp >= phaseEnd);
        phaseOpen = false;
        uint64 bal = AccountInfo(tx.accounts.rushToken).lamports;
        if (bal > 0) {
            IERC20(rush).transfer{accounts: [tx.accounts.rushToken]}(address(0x000000000000000000000000000000000000dEaD), bal);
        }
        emit PhaseClosedEvent(uint64(block.timestamp), bal);
    }

    @account({name: "userAccount", desc: "User account"})
    @account({name: "rushToken", desc: "Rush token account"})
    @account({name: "gateCoinProgram", desc: "GateCoin program account"})
    @account({name: "burnProgram", desc: "Burn program account"})
    function claim() external {
        require(phaseOpen);
        require(block.timestamp < phaseEnd);

        address user = tx.accounts.userAccount.key;
        _materializeS(user);

        uint64 amount = claimable(user);
        require(amount > 0);

        ClaimRecord storage rec = records[user];
        rec.claimed     += amount;
        rec.lastClaimAt  = uint64(block.timestamp);
        totalClaimed    += amount;

        IERC20(rush).transfer{accounts: [tx.accounts.rushToken]}(user, amount);

        (uint64 w, uint64 kTotal) = _wAndK(user);
        uint64 remaining = w > rec.claimed ? w - rec.claimed : 0;
        emit Claimed(user, amount, rec.claimed, remaining, kTotal);
    }

    function claimable(address user) public view returns (uint64) {
        if (!phaseOpen)                   return 0;
        if (block.timestamp >= phaseEnd)  return 0;

        ClaimRecord memory rec = records[user];
        (uint64 w, ) = _wAndKPreview(user);
        if (w <= rec.claimed) return 0;

        uint64 since = uint64(block.timestamp) - (rec.lastClaimAt == 0 ? phaseStart : rec.lastClaimAt);
        uint64 byRate = uint64((uint128(w) * since) / TAU_SECONDS);
        uint64 hardRemaining = w - rec.claimed;
        return byRate < hardRemaining ? byRate : hardRemaining;
    }

    function previewW(address user) external view returns (uint64 w, uint64 kE8) {
        return _wAndKPreview(user);
    }

    function _materializeS(address user) internal {
        ClaimRecord storage rec = records[user];
        if (rec.sCredited != 0) return;
        if (IGateCoin(gateCoin).balanceOf{accounts: [tx.accounts.gateCoinProgram]}(user) == 0) return;
        uint64 s = IGateCoin(gateCoin).spinReward{accounts: [tx.accounts.gateCoinProgram]}(user);
        if (s == 0) return;
        rec.sCredited = s;
        totalCredited += s;
        emit SpinCredited(user, s, totalCredited);
    }

    function _wAndK(address user) internal view returns (uint64 w, uint64 kE8) {
        uint64 s = records[user].sCredited;
        if (s == 0) return (0, 0);

        uint64 nftBal = IGateCoin(gateCoin).balanceOf{accounts: [tx.accounts.gateCoinProgram]}(user);
        uint64 kNftE4 = _kNftE4(nftBal);
        uint64 kBrnE4 = IRushBurn(burnContract).kBurnScaled{accounts: [tx.accounts.burnProgram]}(user);

        kE8 = kNftE4 * kBrnE4;
        w   = uint64((uint128(s) * kE8) / 1e8);
    }

    function _wAndKPreview(address user) internal view returns (uint64 w, uint64 kE8) {
        uint64 nftCount = IGateCoin(gateCoin).balanceOf{accounts: [tx.accounts.gateCoinProgram]}(user);
        if (nftCount == 0) return (0, 0);

        uint64 s = records[user].sCredited;
        if (s == 0) s = IGateCoin(gateCoin).spinReward{accounts: [tx.accounts.gateCoinProgram]}(user);
        if (s == 0) return (0, 0);

        uint64 kNftE4 = _kNftE4(nftCount);
        uint64 kBrnE4 = IRushBurn(burnContract).kBurnScaled{accounts: [tx.accounts.burnProgram]}(user);

        kE8 = kNftE4 * kBrnE4;
        w   = uint64((uint128(s) * kE8) / 1e8);
    }

    function _kNftE4(uint64 nftCount) internal pure returns (uint64) {
        if (nftCount >= 3) return K_NFT_3_E4;
        if (nftCount == 2) return K_NFT_2_E4;
        if (nftCount == 1) return K_NFT_1_E4;
        return E4;
    }

    @account({name: "tokenAccount", desc: "Token account to rescue from"})
    function rescueERC20(address token, uint64 amount) external onlyOwner {
        require(token != rush);
        IERC20(token).transfer{accounts: [tx.accounts.tokenAccount]}(owner, amount);
    }
}

interface IERC20 {
    @program_id("TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA")
    function balanceOf(address account) external view returns (uint64);
    @program_id("TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA")
    function transfer(address to, uint64 amount) external returns (bool);
}

interface IGateCoin {
    @program_id("GateCoinProgram111111111111111111111111111111")
    function balanceOf(address account) external view returns (uint64);
    @program_id("GateCoinProgram111111111111111111111111111111")
    function spinReward(address user) external view returns (uint64);
}

interface IRushBurn {
    @program_id("RushBurnProgram111111111111111111111111111111")
    function kBurnScaled(address user) external view returns (uint64);
}