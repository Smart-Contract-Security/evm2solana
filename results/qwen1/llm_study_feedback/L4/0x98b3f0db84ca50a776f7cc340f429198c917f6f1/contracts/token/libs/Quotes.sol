// SPDX-License-Identifier: Apache-2.0
pragma solidity >=0.8.0;

struct Quote {
    address token;
    uint256 amount;
}

library Quotes {
    function extract(
        Quote[] memory quotes,
        address token
    ) internal pure returns (uint256 sum) {
        sum = 0;
        for (uint256 i = 0; i < quotes.length; i++) {
            if (quotes[i].token == token) {
                sum += quotes[i].amount;
            }
        }
    }
}