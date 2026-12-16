// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC20Minimal {
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function approve(address spender, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
    function allowance(address owner, address spender) external view returns (uint256);
}

interface IPriceOracle {
    function getLatestPrice() external view returns (uint256);
}

interface IRouter {
    function mint(uint256 xautAmount, uint256 minShares) external;
}

library FundConvert {
    function assetToShares(uint256 assetAmount, uint256 nav, uint8 assetDecimals, uint8 shareDecimals) internal pure returns (uint256) {
        if (nav == 0) return 0;
        uint256 decimalsDiff = shareDecimals > assetDecimals ? (10 ** (shareDecimals - assetDecimals)) : 1;
        uint256 divisor = shareDecimals < assetDecimals ? (10 ** (assetDecimals - shareDecimals)) : 1;
        return (assetAmount * decimalsDiff * 1e18) / (nav * divisor);
    }

    function sharesToAsset(uint256 shareAmount, uint256 nav, uint8 assetDecimals, uint8 shareDecimals) internal pure returns (uint256) {
        if (nav == 0) return 0;
        uint256 decimalsDiff = assetDecimals > shareDecimals ? (10 ** (assetDecimals - shareDecimals)) : 1;
        uint256 divisor = assetDecimals < shareDecimals ? (10 ** (shareDecimals - assetDecimals)) : 1;
        return (shareAmount * nav * decimalsDiff) / (1e18 * divisor);
    }
}

@program_id("LedgerDistributionVault11111111111111111111111")
contract LedgerDistributionVault {
    uint8 internal constant XAUT_DECIMALS = 6;
    uint8 internal constant SHARE_DECIMALS = 18;

    @account({writable: true})
    IERC20Minimal public xaut;

    @account({writable: true})
    address public admin;

    @account({writable: true})
    address public distributor;

    @account({writable: true})
    bool public paused;

    @account({writable: true})
    IERC20Minimal public shareToken;

    @account({writable: true})
    address public router;

    @account({writable: true})
    IPriceOracle public navOracle;

    event Deposited(address indexed account, uint256 indexed reqId, uint256 xautIn);
    event PaidOut(
        address indexed distributor,
        uint256 indexed reqId,
        address indexed recipient,
        uint256 xautOut
    );
    event PaidOutXaue(
        address indexed distributor,
        uint256 indexed reqId,
        address indexed recipient,
        uint256 xaueOut
    );
    event XaueMinted(
        address indexed distributor,
        uint256 indexed reqId,
        uint256 xautIn,
        uint256 xaueMinted
    );
    event AdminTransferred(address indexed previousAdmin, address indexed newAdmin);
    event DistributorUpdated(address indexed distributor);
    event XautTokenUpdated(address indexed xaut);
    event ShareTokenUpdated(address indexed shareToken);
    event RoutingUpdated(address indexed router, address indexed shareToken);
    event NavOracleUpdated(address indexed navOracle);
    event Paused(address indexed account);
    event Unpaused(address indexed account);
    event RescueToken(address indexed token, address indexed to, uint256 amount);
    event Upgraded(address indexed implementation);

    error LedgerDistributionVaultUnauthorized();
    error LedgerDistributionVaultBadInput();
    error LedgerDistributionVaultPaused();
    error LedgerDistributionVaultInsufficientXaut();
    error LedgerDistributionVaultInsufficientXaue();
    error LedgerDistributionVaultZeroPrice();

    constructor() {}

    function initialize(
        address xaut_,
        address shareToken_,
        address router_,
        address navOracle_,
        address distributor_,
        address admin_
    ) external {
        if (xaut_ == address(0) || distributor_ == address(0) || admin_ == address(0)) {
            revert LedgerDistributionVaultBadInput();
        }

        xaut = IERC20Minimal(xaut_);
        if (shareToken_ != address(0)) {
            shareToken = IERC20Minimal(shareToken_);
            emit ShareTokenUpdated(shareToken_);
        }
        if (router_ != address(0)) {
            router = router_;
            emit RoutingUpdated(router_, shareToken_);
        }
        if (navOracle_ != address(0)) {
            navOracle = IPriceOracle(navOracle_);
            emit NavOracleUpdated(navOracle_);
        }
        distributor = distributor_;
        admin = admin_;

        emit XautTokenUpdated(xaut_);
        emit DistributorUpdated(distributor_);
    }

    function quoteXaueForXautIn(uint256 xautIn) public view returns (uint256 xaueOut) {
        uint256 nav = navOracle.getLatestPrice();
        if (nav == 0) revert LedgerDistributionVaultZeroPrice();
        return FundConvert.assetToShares(xautIn, nav, XAUT_DECIMALS, SHARE_DECIMALS);
    }

    function quoteXautForXaueOut(uint256 xaueOut) public view returns (uint256 xautIn) {
        uint256 nav = navOracle.getLatestPrice();
        if (nav == 0) revert LedgerDistributionVaultZeroPrice();
        return FundConvert.sharesToAsset(xaueOut, nav, XAUT_DECIMALS, SHARE_DECIMALS);
    }

    function deposit(uint256 reqId, uint256 xautAmount) external whenNotPaused {
        if (xautAmount == 0) revert LedgerDistributionVaultBadInput();
        require(xaut.transferFrom(msg.sender, address(this), xautAmount), "ledger-dist: xaut xfer");
        emit Deposited(msg.sender, reqId, xautAmount);
    }

    function mintXaue(uint256 reqId, uint256 xautAmount)
        external
        whenNotPaused
        onlyDistributor
        returns (uint256 xaueMinted)
    {
        xaueMinted = _mintXaueViaRouter(xautAmount);
        emit XaueMinted(msg.sender, reqId, xautAmount, xaueMinted);
    }

    function payout(uint256 reqId, address recipient, uint256 xautOut)
        external
        whenNotPaused
        onlyDistributor
    {
        if (recipient == address(0) || xautOut == 0) revert LedgerDistributionVaultBadInput();
        if (xaut.balanceOf(address(this)) < xautOut) revert LedgerDistributionVaultInsufficientXaut();

        require(xaut.transfer(recipient, xautOut), "ledger-dist: xaut xfer");
        emit PaidOut(msg.sender, reqId, recipient, xautOut);
    }

    function payoutXaue(uint256 reqId, address recipient, uint256 xaueOut)
        external
        whenNotPaused
        onlyDistributor
    {
        if (recipient == address(0) || xaueOut == 0) revert LedgerDistributionVaultBadInput();
        if (address(shareToken) == address(0)) revert LedgerDistributionVaultBadInput();

        uint256 bal = shareToken.balanceOf(address(this));
        if (bal < xaueOut) {
            if (router == address(0)) revert LedgerDistributionVaultInsufficientXaue();
            uint256 shortfall = xaueOut - bal;
            uint256 xautIn = quoteXautForXaueOut(shortfall);
            _mintXaueViaRouter(xautIn);
        }
        if (shareToken.balanceOf(address(this)) < xaueOut) revert LedgerDistributionVaultInsufficientXaue();

        require(shareToken.transfer(recipient, xaueOut), "ledger-dist: xaue xfer");
        emit PaidOutXaue(msg.sender, reqId, recipient, xaueOut);
    }

    function setAdmin(address newAdmin) external onlyAdmin {
        if (newAdmin == address(0)) revert LedgerDistributionVaultBadInput();
        emit AdminTransferred(admin, newAdmin);
        admin = newAdmin;
    }

    function setDistributor(address newDistributor) external onlyAdmin {
        if (newDistributor == address(0)) revert LedgerDistributionVaultBadInput();
        distributor = newDistributor;
        emit DistributorUpdated(newDistributor);
    }

    function setXautToken(address xaut_) external onlyAdmin {
        if (xaut_ == address(0)) revert LedgerDistributionVaultBadInput();
        xaut = IERC20Minimal(xaut_);
        emit XautTokenUpdated(xaut_);
    }

    function setShareToken(address shareToken_) external onlyAdmin {
        if (shareToken_ == address(0)) revert LedgerDistributionVaultBadInput();
        shareToken = IERC20Minimal(shareToken_);
        emit ShareTokenUpdated(shareToken_);
    }

    function setRouting(address router_, address shareToken_, address navOracle_) external onlyAdmin {
        if (router_ == address(0) || shareToken_ == address(0) || navOracle_ == address(0)) {
            revert LedgerDistributionVaultBadInput();
        }
        router = router_;
        shareToken = IERC20Minimal(shareToken_);
        navOracle = IPriceOracle(navOracle_);
        emit RoutingUpdated(router_, shareToken_);
        emit NavOracleUpdated(navOracle_);
    }

    function pause() external onlyAdmin {
        paused = true;
        emit Paused(msg.sender);
    }

    function unpause() external onlyAdmin {
        paused = false;
        emit Unpaused(msg.sender);
    }

    function rescueERC20(address token, address to, uint256 amount) external onlyAdmin {
        if (to == address(0)) revert LedgerDistributionVaultBadInput();
        if ((token == address(xaut) || token == address(shareToken)) && !paused) {
            revert LedgerDistributionVaultPaused();
        }
        require(IERC20Minimal(token).transfer(to, amount), "ledger-dist: rescue");
        emit RescueToken(token, to, amount);
    }

    function _mintXaueViaRouter(uint256 xautAmount) internal returns (uint256 shareMinted) {
        if (xautAmount == 0) revert LedgerDistributionVaultBadInput();
        if (router == address(0)) revert LedgerDistributionVaultBadInput();
        if (xaut.balanceOf(address(this)) < xautAmount) revert LedgerDistributionVaultInsufficientXaut();

        _approveIfNeeded(xaut, router, xautAmount);
        uint256 beforeBal = shareToken.balanceOf(address(this));
        IRouter(router).mint(xautAmount, 0);
        shareMinted = shareToken.balanceOf(address(this)) - beforeBal;
    }

    function _approveIfNeeded(IERC20Minimal token, address spender, uint256 amount) internal {
        uint256 currentAllowance = token.allowance(address(this), spender);
        if (currentAllowance < amount) {
            require(token.approve(spender, type(uint256).max), "ledger-dist: approve");
        }
    }

    modifier onlyAdmin() {
        if (msg.sender != admin) revert LedgerDistributionVaultUnauthorized();
        _;
    }

    modifier onlyDistributor() {
        if (msg.sender != distributor) revert LedgerDistributionVaultUnauthorized();
        _;
    }

    modifier whenNotPaused() {
        if (paused) revert LedgerDistributionVaultPaused();
        _;
    }
}