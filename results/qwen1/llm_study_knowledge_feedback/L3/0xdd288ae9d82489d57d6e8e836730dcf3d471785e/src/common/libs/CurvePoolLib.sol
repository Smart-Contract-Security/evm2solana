library CurvePoolLib {
    address internal constant NATIVE_TOKEN = address(0xEeeeeEeeeEeEeeEeEeEeeEEEeeeeEeeeeeeeEEeE);

    function getNonNativeTokenInfo(address token)
        internal
        view
        returns (uint64 decimals, string memory name, string memory symbol)
    {
        decimals = 0;
        name = "";
        symbol = "";
    }

    function fillStoreRatesFromBytes(bytes memory result, uint64 nCoins, uint64[] memory storeRates) internal pure {
        if (result.length < 32) return;
        uint64 rateCount = uint64(result.length / 32);
        for (uint64 i = 0; i < nCoins && i < rateCount; i++) {
            uint64 rate = 0;
            for (uint64 j = 0; j < 32; j++) {
                uint64 idx = (i + 1) * 32 + j;
                if (idx < result.length) {
                    rate |= uint64(uint8(result[idx])) << (j * 8);
                }
            }
            storeRates[i] = rate;
        }
    }

    function curveBaseInfo(CurveFactoryRequest calldata params) internal view returns (CurveBaseInfoResponse memory response) {
        response.isRegistered = false;
        response.isMeta = false;
        response.nCoins = 0;
        response.baseNCoins = 0;
        return response;
    }

    function curveFactory(CurveFactoryRequest calldata params) internal view returns (address) {
        return address(0);
    }

    function curveStableFactoryV2(CurveFactoryRequest calldata params)
        internal
        view
        returns (CurveFilterResponseV2 memory response)
    {
        response.isRegistered = false;
        response.isMeta = false;
        response.isLeading = false;
        response.nCoins = 0;
        response.baseNCoins = 0;
        response.oracle = address(0);
        response.storeRates = new uint64[](0);
        return response;
    }
}