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
    function assetToShares(uint256 assets, uint256 nav, uint8 assetDecimals, uint8 shareDecimals) internal pure returns (uint256) {
        if (nav == 0) return 0;
        uint256 factor = 10 ** uint256(shareDecimals);
        uint256 divisor = 10 ** uint256(assetDecimals);
        return (assets * factor) / (nav * divisor);
    }

    function sharesToAsset(uint256 shares, uint256 nav, uint8 assetDecimals, uint8 shareDecimals) internal pure returns (uint256) {
        if (nav == 0) return 0;
        uint256 factor = 10 ** uint256(assetDecimals);
        uint256 divisor = 10 ** uint256(shareDecimals);
        return (shares * nav * divisor) / factor;
    }
}

@program_id("LedgerDistribut1onVau1t11111111111111111111")
contract LedgerDistributionVault {
    uint8 internal constant XAUT_DECIMALS = 6;
    uint8 internal constant SHARE_DECIMALS = 18;

    address public xaut;

    address public admin;
    address public distributor;
    bool public paused;
    address public shareToken;
    address public router;
    address public navOracle;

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

    @payer(payer)
    constructor(address xaut_, address shareToken_, address router_, address navOracle_, address distributor_, address admin_, address payer) {
        initialize(xaut_, shareToken_, router_, navOracle_, distributor_, admin_);
    }

    function initialize(
        address xaut_,
        address shareToken_,
        address router_,
        address navOracle_,
        address distributor_,
        address admin_
    ) public {
        if (xaut_ == address(0) || distributor_ == address(0) || admin_ == address(0)) {
            revert("LedgerDistributionVaultBadInput");
        }

        xaut = xaut_;
        if (shareToken_ != address(0)) {
            shareToken = shareToken_;
            emit ShareTokenUpdated(shareToken_);
        }
        if (router_ != address(0)) {
            router = router_;
            emit RoutingUpdated(router_, shareToken_);
        }
        if (navOracle_ != address(0)) {
            navOracle = navOracle_;
            emit NavOracleUpdated(navOracle_);
        }
        distributor = distributor_;
        admin = admin_;

        emit XautTokenUpdated(xaut_);
        emit DistributorUpdated(distributor_);
    }

    function quoteXaueForXautIn(uint256 xautIn) public view returns (uint256 xaueOut) {
        uint256 nav = IPriceOracle(navOracle).getLatestPrice();
        if (nav == 0) revert("LedgerDistributionVaultZeroPrice");
        return FundConvert.assetToShares(xautIn, nav, XAUT_DECIMALS, SHARE_DECIMALS);
    }

    function quoteXautForXaueOut(uint256 xaueOut) public view returns (uint256 xautIn) {
        uint256 nav = IPriceOracle(navOracle).getLatestPrice();
        if (nav == 0) revert("LedgerDistributionVaultZeroPrice");
        return FundConvert.sharesToAsset(xaueOut, nav, XAUT_DECIMALS, SHARE_DECIMALS);
    }

    function deposit(uint256 reqId, uint256 xautAmount) external {
        if (paused) revert("LedgerDistributionVaultPaused");
        if (xautAmount == 0) revert("LedgerDistributionVaultBadInput");
        require(IERC20Minimal(xaut).transferFrom(tx.accounts[0].key, address(this), xautAmount), "ledger-dist: xaut xfer");
        emit Deposited(tx.accounts[0].key, reqId, xautAmount);
    }

    function mintXaue(uint256 reqId, uint256 xautAmount)
        external
        returns (uint256 xaueMinted)
    {
        if (paused) revert("LedgerDistributionVaultPaused");
        if (tx.accounts[0].key != distributor) revert("LedgerDistributionVaultUnauthorized");
        xaueMinted = _mintXaueViaRouter(xautAmount);
        emit XaueMinted(tx.accounts[0].key, reqId, xautAmount, xaueMinted);
    }

    function payout(uint256 reqId, address recipient, uint256 xautOut)
        external
    {
        if (paused) revert("LedgerDistributionVaultPaused");
        if (tx.accounts[0].key != distributor) revert("LedgerDistributionVaultUnauthorized");
        if (recipient == address(0) || xautOut == 0) revert("LedgerDistributionVaultBadInput");
        if (IERC20Minimal(xaut).balanceOf(address(this)) < xautOut) revert("LedgerDistributionVaultInsufficientXaut");

        require(IERC20Minimal(xaut).transfer(recipient, xautOut), "ledger-dist: xaut xfer");
        emit PaidOut(tx.accounts[0].key, reqId, recipient, xautOut);
    }

    function payoutXaue(uint256 reqId, address recipient, uint256 xaueOut)
        external
    {
        if (paused) revert("LedgerDistributionVaultPaused");
        if (tx.accounts[0].key != distributor) revert("LedgerDistributionVaultUnauthorized");
        if (recipient == address(0) || xaueOut == 0) revert("LedgerDistributionVaultBadInput");
        if (shareToken == address(0)) revert("LedgerDistributionVaultBadInput");

        uint256 bal = IERC20Minimal(shareToken).balanceOf(address(this));
        if (bal < xaueOut) {
            if (router == address(0)) revert("LedgerDistributionVaultInsufficientXaue");
            uint256 shortfall = xaueOut - bal;
            uint256 xautIn = quoteXautForXaueOut(shortfall);
            _mintXaueViaRouter(xautIn);
        }
        if (IERC20Minimal(shareToken).balanceOf(address(this)) < xaueOut) revert("LedgerDistributionVaultInsufficientXaue");

        require(IERC20Minimal(shareToken).transfer(recipient, xaueOut), "ledger-dist: xaue xfer");
        emit PaidOutXaue(tx.accounts[0].key, reqId, recipient, xaueOut);
    }

    function setAdmin(address newAdmin) external {
        if (tx.accounts[0].key != admin) revert("LedgerDistributionVaultUnauthorized");
        if (newAdmin == address(0)) revert("LedgerDistributionVaultBadInput");
        emit AdminTransferred(admin, newAdmin);
        admin = newAdmin;
    }

    function setDistributor(address newDistributor) external {
        if (tx.accounts[0].key != admin) revert("LedgerDistributionVaultUnauthorized");
        if (newDistributor == address(0)) revert("LedgerDistributionVaultBadInput");
        distributor = newDistributor;
        emit DistributorUpdated(newDistributor);
    }

    function setXautToken(address xaut_) external {
        if (tx.accounts[0].key != admin) revert("LedgerDistributionVaultUnauthorized");
        if (xaut_ == address(0)) revert("LedgerDistributionVaultBadInput");
        xaut = xaut_;
        emit XautTokenUpdated(xaut_);
    }

    function setShareToken(address shareToken_) external {
        if (tx.accounts[0].key != admin) revert("LedgerDistributionVaultUnauthorized");
        if (shareToken_ == address(0)) revert("LedgerDistributionVaultBadInput");
        shareToken = shareToken_;
        emit ShareTokenUpdated(shareToken_);
    }

    function setRouting(address router_, address shareToken_, address navOracle_) external {
        if (tx.accounts[0].key != admin) revert("LedgerDistributionVaultUnauthorized");
        if (router_ == address(0) || shareToken_ == address(0) || navOracle_ == address(0)) {
            revert("LedgerDistributionVaultBadInput");
        }
        router = router_;
        shareToken = shareToken_;
        navOracle = navOracle_;
        emit RoutingUpdated(router_, shareToken_);
        emit NavOracleUpdated(navOracle_);
    }

    function pause() external {
        if (tx.accounts[0].key != admin) revert("LedgerDistributionVaultUnauthorized");
        paused = true;
        emit Paused(tx.accounts[0].key);
    }

    function unpause() external {
        if (tx.accounts[0].key != admin) revert("LedgerDistributionVaultUnauthorized");
        paused = false;
        emit Unpaused(tx.accounts[0].key);
    }

    function rescueERC20(address token, address to, uint256 amount) external {
        if (tx.accounts[0].key != admin) revert("LedgerDistributionVaultUnauthorized");
        if (to == address(0)) revert("LedgerDistributionVaultBadInput");
        if ((token == xaut || token == shareToken) && !paused) {
            revert("LedgerDistributionVaultPaused");
        }
        require(IERC20Minimal(token).transfer(to, amount), "ledger-dist: rescue");
        emit RescueToken(token, to, amount);
    }

    function _mintXaueViaRouter(uint256 xautAmount) internal returns (uint256 shareMinted) {
        if (xautAmount == 0) revert("LedgerDistributionVaultBadInput");
        if (router == address(0)) revert("LedgerDistributionVaultBadInput");
        if (IERC20Minimal(xaut).balanceOf(address(this)) < xautAmount) revert("LedgerDistributionVaultInsufficientXaut");

        _approveIfNeeded(xaut, router, xautAmount);
        uint256 beforeBal = IERC20Minimal(shareToken).balanceOf(address(this));
        IRouter(router).mint(xautAmount, 0);
        shareMinted = IERC20Minimal(shareToken).balanceOf(address(this)) - beforeBal;
    }

    function _approveIfNeeded(address token, address spender, uint256 amount) internal {
        uint256 currentAllowance = IERC20Minimal(token).allowance(address(this), spender);
        if (currentAllowance < amount) {
            require(IERC20Minimal(token).approve(spender, type(uint256).max), "ledger-dist: approve");
        }
    }
}