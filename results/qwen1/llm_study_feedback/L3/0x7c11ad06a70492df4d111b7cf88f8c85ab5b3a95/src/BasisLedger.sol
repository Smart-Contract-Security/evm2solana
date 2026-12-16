contract BasisLedger {
    struct Tranche {
        address token;
        uint128 amount;
        uint128 ethSpent;
        uint40  boughtAt;
        bool    sold;
    }

    function pushTranche(
        Tranche[] storage tranches,
        address token,
        uint256 amount,
        uint256 ethSpent
    ) internal returns (uint256 index) {
        require(amount <= type(uint128).max, "AmountOverflow");
        require(ethSpent <= type(uint128).max, "EthSpentOverflow");
        index = tranches.length;
        tranches.push(Tranche({
            token: token,
            amount: uint128(amount),
            ethSpent: uint128(ethSpent),
            boughtAt: uint40(block.timestamp),
            sold: false
        }));
    }

    function markSold(Tranche storage t) internal {
        t.sold = true;
    }

    function gainBps(Tranche memory t, uint256 ethPerToken1e18) internal pure returns (uint256) {
        uint256 ethValue = (uint256(t.amount) * ethPerToken1e18) / 1e18;
        if (ethValue <= t.ethSpent) return 0;
        unchecked {
            return ((ethValue - t.ethSpent) * 10_000) / t.ethSpent;
        }
    }
}