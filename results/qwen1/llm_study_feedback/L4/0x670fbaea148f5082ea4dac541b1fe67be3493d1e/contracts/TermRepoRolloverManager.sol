//SPDX-License-Identifier: Unlicense
pragma solidity ^0.8.22;

interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

interface ITermAuctionBidLocker {
    function auctionEndTime() external view returns (uint256);
    function purchaseToken() external view returns (address);
    function collateralTokens(IERC20 token) external view returns (bool);
    function termAuction() external view returns (address);
    function termAuctionId() external view returns (bytes32);
    function termRepoId() external view returns (bytes32);
    function dayCountFractionMantissa() external view returns (uint256);
    function termRepoServicer() external view returns (address);
    function lockRolloverBid(TermAuctionBid memory bid) external;
}

interface ITermAuctionOfferLocker {}

interface ITermEventEmitter {
    function emitTermRepoRolloverManagerInitialized(bytes32 termRepoId, address manager) external;
    function emitRolloverProcessed(bytes32 termRepoId, address borrower) external;
    function emitRolloverTermApproved(bytes32 termRepoId, bytes32 auctionId) external;
    function emitRolloverTermApprovalRevoked(bytes32 termRepoId, bytes32 auctionId) external;
    function emitRolloverElection(bytes32 termRepoId, bytes32 futureTermRepoId, address borrower, address rolloverAuctionBidLocker, uint256 rolloverAmount, bytes32 rolloverBidPriceHash) external;
    function emitRolloverCancellation(bytes32 termRepoId, address borrower) external;
    function emitTermContractUpgraded(address oldImpl, address newImpl) external;
}

interface ITermRepoCollateralManager {
    function numOfAcceptedCollateralTokens() external view returns (uint256);
    function collateralTokens(uint256 index) external view returns (address);
    function approveRolloverAuction(address termAuction) external;
    function getCollateralBalances(address borrower) external view returns (address[] memory, uint256[] memory);
}

interface ITermRepoServicer {
    function endOfRepurchaseWindow() external view returns (uint256);
    function maturityTimestamp() external view returns (uint256);
    function purchaseToken() external view returns (address);
    function getBorrowerRepurchaseObligation(address borrower) external view returns (uint256);
    function approveRolloverAuction(address termAuction) external;
    function servicingFee() external view returns (uint256);
}

interface ITermController {
    function isTermDeployed(address contractAddress) external view returns (bool);
    function isFactoryDeployed(address contractAddress) external view returns (bool);
}

struct Exp {
    uint256 mantissa;
}

contract ExponentialNoError {
    uint256 internal constant expScale = 1e18;

    function mul_(Exp memory a, Exp memory b) internal pure returns (Exp memory) {
        return Exp({mantissa: (a.mantissa * b.mantissa) / expScale});
    }

    function div_(Exp memory a, Exp memory b) internal pure returns (Exp memory) {
        return Exp({mantissa: (a.mantissa * expScale) / b.mantissa});
    }

    function truncate(Exp memory exp) internal pure returns (uint256) {
        return exp.mantissa / expScale;
    }
}

struct TermAuctionBid {
    bytes32 id;
    address bidder;
    bytes32 bidPriceHash;
    uint256 bidPriceRevealed;
    uint256 amount;
    address[] collateralTokens;
    uint256[] collateralAmounts;
    address purchaseToken;
    bool isRollover;
    address rolloverPairOffTermRepoServicer;
    bool isRevealed;
}

struct TermRepoRolloverElection {
    address rolloverAuctionBidLocker;
    uint256 rolloverAmount;
    bytes32 rolloverBidPriceHash;
    bool processed;
}

struct TermRepoRolloverElectionSubmission {
    address rolloverAuctionBidLocker;
    uint256 rolloverAmount;
    bytes32 rolloverBidPriceHash;
}

@program_id("TermRepoRo11overManager11111111111111111111")
contract TermRepoRolloverManager is ExponentialNoError {
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant DEVOPS_ROLE = keccak256("DEVOPS_ROLE");
    bytes32 public constant INITIALIZER_ROLE = keccak256("INITIALIZER_ROLE");
    bytes32 public constant ROLLOVER_BID_FULFILLER_ROLE = keccak256("ROLLOVER_BID_FULFILLER_ROLE");
    bytes32 public constant DIAMOND_ROLE = keccak256("DIAMOND_ROLE");

    bytes32 public termRepoId;
    address internal termRepoCollateralManagerAddr;
    address internal termRepoServicerAddr;
    address public termControllerAddr;
    address internal emitterAddr;
    mapping(address => bool) internal approvedRolloverAuctionBidLockers;
    mapping(address => TermRepoRolloverElection) internal rolloverElections;
    bool internal termContractPaired;
    mapping(bytes32 => mapping(address => bool)) internal roles;
    bool private initialized;

    modifier notPastRepaymentWindow() {
        ITermRepoServicer servicer = ITermRepoServicer(termRepoServicerAddr);
        require(block.timestamp < servicer.endOfRepurchaseWindow(), "EndOfRepurchaseWindowReached");
        _;
    }

    modifier notTermContractPaired() {
        require(!termContractPaired, "AlreadyTermContractPaired");
        termContractPaired = true;
        _;
    }

    modifier onlyRole(bytes32 role) {
        require(roles[role][tx.accounts[0].key], "Unauthorized");
        _;
    }

    constructor() {}

    function _grantRole(bytes32 role, address account) internal {
        roles[role][account] = true;
    }

    function initialize(
        string calldata termRepoId_,
        address termRepoServicer_,
        address termRepoCollateralManager_,
        address termController_,
        address termInitializer_
    ) external {
        require(!initialized, "Already initialized");
        initialized = true;

        termRepoId = keccak256(abi.encodePacked(termRepoId_));
        termRepoCollateralManagerAddr = termRepoCollateralManager_;
        termRepoServicerAddr = termRepoServicer_;
        termControllerAddr = termController_;

        termContractPaired = false;

        _grantRole(INITIALIZER_ROLE, termInitializer_);
    }

    function pairTermContracts(
        address termRepoServicer_,
        address termDiamond_,
        address emitter_,
        address devopsMultisig_,
        address adminWallet_
    ) external onlyRole(INITIALIZER_ROLE) notTermContractPaired {
        emitterAddr = emitter_;
        _grantRole(ROLLOVER_BID_FULFILLER_ROLE, termRepoServicer_);
        _grantRole(DEVOPS_ROLE, devopsMultisig_);
        _grantRole(ADMIN_ROLE, adminWallet_);
        _grantRole(DIAMOND_ROLE, termDiamond_);

        ITermEventEmitter(emitterAddr).emitTermRepoRolloverManagerInitialized(
            termRepoId,
            address(this)
        );
    }

    function electRollover(
        TermRepoRolloverElectionSubmission calldata termRepoRolloverElectionSubmission
    ) external notPastRepaymentWindow {
        _electRolloverInternal(tx.accounts[0].key, termRepoRolloverElectionSubmission);
    }

    function electRollover(
        address borrower,
        TermRepoRolloverElectionSubmission calldata termRepoRolloverElectionSubmission
    ) external notPastRepaymentWindow onlyRole(DIAMOND_ROLE) {
        _electRolloverInternal(borrower, termRepoRolloverElectionSubmission);
    }

    function getRolloverInstructions(
        address borrower
    ) external view returns (TermRepoRolloverElection memory) {
        return rolloverElections[borrower];
    }

    function cancelRollover() external {
        address borrower = tx.accounts[0].key;
        _cancelRolloverInternal(borrower);
    }

    function cancelRollover(address borrower) external onlyRole(DIAMOND_ROLE) {
        _cancelRolloverInternal(borrower);
    }

    function fulfillRollover(
        address borrower
    ) external onlyRole(ROLLOVER_BID_FULFILLER_ROLE) {
        rolloverElections[borrower].processed = true;
        ITermEventEmitter(emitterAddr).emitRolloverProcessed(termRepoId, borrower);
    }

    function approveRolloverAuction(
        address auctionBidLockerAddr
    ) external notPastRepaymentWindow onlyRole(ADMIN_ROLE) {
        ITermAuctionBidLocker auctionBidLocker = ITermAuctionBidLocker(auctionBidLockerAddr);
        ITermController controller = ITermController(termControllerAddr);
        ITermRepoServicer servicer = ITermRepoServicer(termRepoServicerAddr);
        ITermRepoCollateralManager collateralManager = ITermRepoCollateralManager(termRepoCollateralManagerAddr);

        require(controller.isTermDeployed(auctionBidLockerAddr) || controller.isFactoryDeployed(auctionBidLockerAddr), "NotTermContract");

        require(auctionBidLocker.auctionEndTime() < servicer.endOfRepurchaseWindow(), "AuctionEndsAfterRepayment");
        require(auctionBidLocker.auctionEndTime() >= servicer.maturityTimestamp(), "AuctionEndsBeforeMaturity");
        require(servicer.purchaseToken() == auctionBidLocker.purchaseToken(), "DifferentPurchaseToken");

        uint256 numOfAcceptedCollateralTokens = collateralManager.numOfAcceptedCollateralTokens();

        for (uint256 i = 0; i < numOfAcceptedCollateralTokens; ++i) {
            IERC20 supportedIERC20Collateral = IERC20(collateralManager.collateralTokens(i));
            require(auctionBidLocker.collateralTokens(supportedIERC20Collateral), "CollateralTokenNotSupported");
        }

        approvedRolloverAuctionBidLockers[auctionBidLockerAddr] = true;

        address termAuction = auctionBidLocker.termAuction();

        servicer.approveRolloverAuction(termAuction);
        collateralManager.approveRolloverAuction(termAuction);

        _grantRole(ROLLOVER_BID_FULFILLER_ROLE, termAuction);

        ITermEventEmitter(emitterAddr).emitRolloverTermApproved(
            termRepoId,
            auctionBidLocker.termAuctionId()
        );
    }

    function revokeRolloverApproval(
        address auctionBidLockerAddr
    ) external onlyRole(ADMIN_ROLE) {
        ITermAuctionBidLocker auctionBidLocker = ITermAuctionBidLocker(auctionBidLockerAddr);
        approvedRolloverAuctionBidLockers[auctionBidLockerAddr] = false;

        ITermEventEmitter(emitterAddr).emitRolloverTermApprovalRevoked(
            termRepoId,
            auctionBidLocker.termAuctionId()
        );
    }

    function _electRolloverInternal(
        address borrower,
        TermRepoRolloverElectionSubmission calldata termRepoRolloverElectionSubmission
    ) internal {
        ITermRepoServicer servicer = ITermRepoServicer(termRepoServicerAddr);
        uint256 borrowerRepurchaseObligation = servicer.getBorrowerRepurchaseObligation(borrower);
        require(borrowerRepurchaseObligation > 0, "ZeroBorrowerRepurchaseObligation");
        require(approvedRolloverAuctionBidLockers[termRepoRolloverElectionSubmission.rolloverAuctionBidLocker], "RolloverAddressNotApproved");

        require(!rolloverElections[borrower].processed, "RolloverProcessedToTerm");

        require(termRepoRolloverElectionSubmission.rolloverAmount > 0, "InvalidParameters");

        require(borrowerRepurchaseObligation >= termRepoRolloverElectionSubmission.rolloverAmount, "BorrowerRepurchaseObligationInsufficient");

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

        ITermAuctionBidLocker auctionBidLocker = ITermAuctionBidLocker(termRepoRolloverElectionSubmission.rolloverAuctionBidLocker);

        ITermEventEmitter(emitterAddr).emitRolloverElection(
            termRepoId,
            auctionBidLocker.termRepoId(),
            borrower,
            termRepoRolloverElectionSubmission.rolloverAuctionBidLocker,
            termRepoRolloverElectionSubmission.rolloverAmount,
            termRepoRolloverElectionSubmission.rolloverBidPriceHash
        );

        _processRollover(borrower);
    }

    function _cancelRolloverInternal(address borrower) internal {
        ITermRepoServicer servicer = ITermRepoServicer(termRepoServicerAddr);
        require(servicer.getBorrowerRepurchaseObligation(borrower) > 0, "ZeroBorrowerRepurchaseObligation");

        require(rolloverElections[borrower].rolloverAmount > 0, "NoRolloverToCancel");

        require(!rolloverElections[borrower].processed, "RolloverProcessedToTerm");

        rolloverElections[borrower].rolloverAmount = 0;

        _processRollover(borrower);

        delete rolloverElections[borrower];

        ITermEventEmitter(emitterAddr).emitRolloverCancellation(termRepoId, borrower);
    }

    function _processRollover(address borrowerToRollover) internal {
        TermRepoRolloverElection memory rolloverElection = rolloverElections[borrowerToRollover];

        ITermAuctionBidLocker termAuctionBidLocker = ITermAuctionBidLocker(rolloverElection.rolloverAuctionBidLocker);
        ITermRepoServicer futureTermRepoServicer = ITermRepoServicer(termAuctionBidLocker.termRepoServicer());
        ITermRepoServicer servicer = ITermRepoServicer(termRepoServicerAddr);
        ITermRepoCollateralManager collateralManager = ITermRepoCollateralManager(termRepoCollateralManagerAddr);

        uint256 servicingFeeProRatedMantissa = mul_(
            Exp({mantissa: termAuctionBidLocker.dayCountFractionMantissa()}),
            Exp({mantissa: futureTermRepoServicer.servicingFee()})
        ).mantissa;

        uint256 bidAmount;

        if (rolloverElection.rolloverAmount > 0) {
            bidAmount = truncate(
                div_(
                    Exp({mantissa: rolloverElection.rolloverAmount * expScale}),
                    Exp({mantissa: expScale - servicingFeeProRatedMantissa})
                )
            );
        } else {
            bidAmount = 0;
        }

        (address[] memory collateralTokens, ) = collateralManager.getCollateralBalances(borrowerToRollover);

        uint256[] memory collateralAmounts = new uint256[](collateralTokens.length);

        TermAuctionBid memory termAuctionBid = TermAuctionBid({
            id: keccak256(abi.encodePacked(address(this), borrowerToRollover)),
            bidder: borrowerToRollover,
            bidPriceHash: rolloverElection.rolloverBidPriceHash,
            bidPriceRevealed: 0,
            amount: bidAmount,
            collateralTokens: collateralTokens,
            collateralAmounts: collateralAmounts,
            purchaseToken: servicer.purchaseToken(),
            isRollover: true,
            rolloverPairOffTermRepoServicer: termRepoServicerAddr,
            isRevealed: false
        });

        termAuctionBidLocker.lockRolloverBid(termAuctionBid);
    }

    function _authorizeUpgrade(address impl) internal onlyRole(DEVOPS_ROLE) {
        ITermEventEmitter(emitterAddr).emitTermContractUpgraded(address(this), impl);
    }
}