// SPDX-License-Identifier: Apache-2.0

struct Quote {
    address token;
    uint256 amount;
}

library Quotes {
    function extract(
        Quote[] memory quotes,
        address token
    ) internal pure returns (uint64 sum) {
        sum = 0;
        for (uint64 i = 0; i < uint64(quotes.length); i++) {
            if (quotes[i].token == token) {
                sum += uint64(quotes[i].amount);
            }
        }
    }
}