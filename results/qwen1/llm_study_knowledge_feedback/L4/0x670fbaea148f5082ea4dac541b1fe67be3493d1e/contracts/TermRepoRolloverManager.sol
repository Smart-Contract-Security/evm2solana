contract TermRepoRolloverManager {
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant DEVOPS_ROLE = keccak256("DEVOPS_ROLE");
    bytes32 public constant INITIALIZER_ROLE = keccak256("INITIALIZER_ROLE");
    bytes32 public constant ROLLOVER_BID_FULFILLER_ROLE = keccak256("ROLLOVER_BID_FULFILLER_ROLE");
    bytes32 public constant DIAMOND_ROLE = keccak256("DIAMOND_ROLE");

    struct Exp {
        uint64 mantissa;
    }

    struct TermRepoRolloverElection {
        address rolloverAuctionBidLocker;
        uint64 rolloverAmount;
        bytes32 rolloverBidPriceHash;
        bool processed;
    }

    struct TermRepoRolloverElectionSubmission {
        address rolloverAuctionBidLocker;
        uint64 rolloverAmount;
        bytes32 rolloverBidPriceHash;
    }

    struct TermAuctionBid {
        bytes32 id;
        address bidder;
        bytes32 bidPriceHash;
        uint64 bidPriceRevealed;
        uint64 amount;
        address[] collateralTokens;
        uint64[] collateralAmounts;
        address purchaseToken;
        bool isRollover;
        address rolloverPairOffTermRepoServicer;
        bool isRevealed;
    }

    bytes32 public termRepoId;
    address internal termRepoCollateralManager;
    address internal termRepoServicer;
    address public termController;
    address internal emitter;

    mapping(address => bool) internal approvedRolloverAuctionBidLockers;
    mapping(address => TermRepoRolloverElection) internal rolloverElections;
    mapping(address => mapping(bytes32 => bool)) internal _roles;

    bool internal termContractPaired;
    bool internal _initialized;

    uint64 public constant expScale = 1e18;

    modifier onlyRole(bytes32 role) {
        require(_roles[tx.accounts.signer.key][role], "Unauthorized");
        _;
    }

    modifier initializer() {
        require(!_initialized, "Already initialized");
        _initialized = true;
        _;
    }

    @payer(payer)
    @space(10240)
    constructor(@signer @mutable address payer) {
    }

    function initialize(
        string calldata termRepoId_,
        address termRepoServicer_,
        address termRepoCollateralManager_,
        address termController_,
        address termInitializer_
    ) external initializer {
        termRepoId = keccak256(abi.encodePacked(termRepoId_));
        termRepoCollateralManager = termRepoCollateralManager_;
        termRepoServicer = termRepoServicer_;
        termController = termController_;
        termContractPaired = false;
        _grantRole(INITIALIZER_ROLE, termInitializer_);
    }

    function pairTermContracts(
        address termRepoServicer_,
        address termDiamond_,
        address emitter_,
        address devopsMultisig_,
        address adminWallet_
    ) external onlyRole(INITIALIZER_ROLE) {
        require(!termContractPaired, "Already paired");
        termContractPaired = true;
        emitter = emitter_;
        _grantRole(ROLLOVER_BID_FULFILLER_ROLE, termRepoServicer_);
        _grantRole(DEVOPS_ROLE, devopsMultisig_);
        _grantRole(ADMIN_ROLE, adminWallet_);
        _grantRole(DIAMOND_ROLE, termDiamond_);
    }

    function electRollover(
        TermRepoRolloverElectionSubmission calldata termRepoRolloverElectionSubmission
    ) external {
        _electRolloverInternal(tx.accounts.signer.key, termRepoRolloverElectionSubmission);
    }

    function electRollover(
        address borrower,
        TermRepoRolloverElectionSubmission calldata termRepoRolloverElectionSubmission
    ) external onlyRole(DIAMOND_ROLE) {
        _electRolloverInternal(borrower, termRepoRolloverElectionSubmission);
    }

    function getRolloverInstructions(
        address borrower
    ) external view returns (TermRepoRolloverElection memory) {
        return rolloverElections[borrower];
    }

    function cancelRollover() external {
        address borrower = tx.accounts.signer.key;
        _cancelRolloverInternal(borrower);
    }

    function cancelRollover(address borrower) external onlyRole(DIAMOND_ROLE) {
        _cancelRolloverInternal(borrower);
    }

    function fulfillRollover(
        address borrower
    ) external onlyRole(ROLLOVER_BID_FULFILLER_ROLE) {
        rolloverElections[borrower].processed = true;
    }

    function approveRolloverAuction(
        address auctionBidLocker
    ) external onlyRole(ADMIN_ROLE) {
        approvedRolloverAuctionBidLockers[auctionBidLocker] = true;
    }

    function revokeRolloverApproval(
        address auctionBidLocker
    ) external onlyRole(ADMIN_ROLE) {
        approvedRolloverAuctionBidLockers[auctionBidLocker] = false;
    }

    function _electRolloverInternal(
        address borrower,
        TermRepoRolloverElectionSubmission calldata termRepoRolloverElectionSubmission
    ) internal {
        require(approvedRolloverAuctionBidLockers[termRepoRolloverElectionSubmission.rolloverAuctionBidLocker], "Not approved");
        require(!rolloverElections[borrower].processed, "Processed");
        require(termRepoRolloverElectionSubmission.rolloverAmount > 0, "Zero amount");

        if (
            rolloverElections[borrower].rolloverAuctionBidLocker != address(0) &&
            rolloverElections[borrower].rolloverAuctionBidLocker != termRepoRolloverElectionSubmission.rolloverAuctionBidLocker
        ) {
            rolloverElections[borrower].rolloverAmount = 0;
            _processRollover(borrower);
        }

        rolloverElections[borrower] = TermRepoRolloverElection({
            rolloverAuctionBidLocker: termRepoRolloverElectionSubmission.rolloverAuctionBidLocker,
            rolloverAmount: termRepoRolloverElectionSubmission.rolloverAmount,
            rolloverBidPriceHash: termRepoRolloverElectionSubmission.rolloverBidPriceHash,
            processed: false
        });

        _processRollover(borrower);
    }

    function _cancelRolloverInternal(address borrower) internal {
        require(rolloverElections[borrower].rolloverAmount > 0, "No rollover");
        require(!rolloverElections[borrower].processed, "Processed");

        rolloverElections[borrower].rolloverAmount = 0;
        _processRollover(borrower);
        delete rolloverElections[borrower];
    }

    function _processRollover(address borrowerToRollover) internal {
        TermRepoRolloverElection memory rolloverElection = rolloverElections[borrowerToRollover];

        uint64 bidAmount = 0;
        if (rolloverElection.rolloverAmount > 0) {
            bidAmount = rolloverElection.rolloverAmount;
        }

        address[] memory collateralTokens = new address[](0);
        uint64[] memory collateralAmounts = new uint64[](0);

        TermAuctionBid memory termAuctionBid = TermAuctionBid({
            id: keccak256(abi.encodePacked(tx.accounts.dataAccount.key, borrowerToRollover)),
            bidder: borrowerToRollover,
            bidPriceHash: rolloverElection.rolloverBidPriceHash,
            bidPriceRevealed: 0,
            amount: bidAmount,
            collateralTokens: collateralTokens,
            collateralAmounts: collateralAmounts,
            purchaseToken: address(0),
            isRollover: true,
            rolloverPairOffTermRepoServicer: termRepoServicer,
            isRevealed: false
        });
    }

    function _authorizeUpgrade(address impl) internal onlyRole(DEVOPS_ROLE) {
    }

    function _grantRole(bytes32 role, address account) internal {
        _roles[account][role] = true;
    }

    function mul_(Exp memory a, Exp memory b) internal pure returns (Exp memory) {
        return Exp({mantissa: a.mantissa * b.mantissa / expScale});
    }

    function div_(Exp memory a, Exp memory b) internal pure returns (Exp memory) {
        return Exp({mantissa: a.mantissa * expScale / b.mantissa});
    }

    function truncate(Exp memory exp) internal pure returns (uint64) {
        return exp.mantissa / expScale;
    }
}