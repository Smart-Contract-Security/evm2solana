// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

enum Dex { CURVE_STABLE_NG, CURVE_CRYPTO }

struct CurveFactoryRequest {
    address pool;
    address metaRegistry;
    Dex dex;
}

struct MetaPoolInfo {
    address basePoolAddr;
    uint256 nCoins;
    bool ng;
    uint256[] balances;
    uint256[] decimals;
    uint256[] StoredRates;
    address[] tokens;
    string[] names;
    string[] symbols;
    address lpToken;
    uint256 fee;
    uint256 totalSupply;
    uint256 futureATime;
    uint256 futureA;
    uint256 initialATime;
    uint256 initialA;
    uint256 OffPegFeeMultiplier;
}

struct CurveStableResponseV3 {
    address[] tokens;
    uint256[] balances;
    string[] names;
    string[] symbols;
    uint256[] decimals;
    uint256[] assetTypes;
    uint256[] storeRates;
    uint256 blockNumber;
    bool isMeta;
    uint256 nCoins;
    uint256 fee;
    uint256 adminFee;
    uint256 offPegFeeMultiplier;
    uint256 futureATime;
    uint256 futureA;
    uint256 initialATime;
    uint256 initialA;
    uint256 aPrecision;
    uint256[] actualBalances;
    MetaPoolInfo metaPool;
}

struct CurveCryptoResponseV2 {
    uint256 nCoins;
    uint256 blockNumber;
    address[] tokens;
    uint256[] decimals;
    uint256[] balances;
    string[] names;
    string[] symbols;
    uint256[2] initialAGamma;
    uint256[2] futureAGamma;
    uint256 initialAGammaTime;
    uint256 futureAGammaTime;
    uint256[] priceScales;
    uint256 D;
    uint256 feeGamma;
    uint256 midFee;
    uint256 outFee;
    bool isKilled;
    uint256[] actualBalances;
    bool isStableMath;
}

interface IERC20 {
    function decimals() external view returns (uint8);
    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
}

interface ICurveStablePool {
    function stored_rates() external view returns (uint256[] memory);
    function fee() external view returns (uint256);
    function admin_fee() external view returns (uint256);
    function offpeg_fee_multiplier() external view returns (uint256);
    function D_ma_time() external view returns (uint256);
    function future_A_time() external view returns (uint256);
    function future_A() external view returns (uint256);
    function initial_A_time() external view returns (uint256);
    function initial_A() external view returns (uint256);
    function A_precise() external view returns (uint256);
    function A() external view returns (uint256);
}

interface ICurveMetaRegistry {
    function is_meta(address pool) external view returns (bool);
    function get_n_coins(address pool) external view returns (uint256);
    function get_coins(address pool) external view returns (address[8] memory);
    function get_balances(address pool) external view returns (uint256[8] memory);
    function get_lp_token(address pool) external view returns (address);
    function get_base_pool(address pool) external view returns (address);
    function get_registry_handlers_from_pool(address pool) external view returns (address[10] memory);
    function get_base_registry(address handler) external view returns (address);
}

interface ICurveStableFactory {
    function get_pool_asset_types(address pool) external view returns (uint256[] memory);
}

interface ICurveCryptoPool {
    function initial_A_gamma() external view returns (uint256[2] memory);
    function future_A_gamma() external view returns (uint256[2] memory);
    function initial_A_gamma_time() external view returns (uint256);
    function future_A_gamma_time() external view returns (uint256);
    function price_scale() external view returns (uint256);
    function price_scale(uint256 i) external view returns (uint256);
    function D() external view returns (uint256);
    function fee_gamma() external view returns (uint256);
    function mid_fee() external view returns (uint256);
    function out_fee() external view returns (uint256);
}

library CurvePoolLib {
    address constant NATIVE_TOKEN = 0xEeeeeEeeeEeEeeEeEeEeeEEEeeeeEeeeeeeeEEeE;

    function getNonNativeTokenInfo(address token) internal view returns (uint256 dec, string memory n, string memory s) {
        IERC20 t = IERC20(token);
        dec = uint256(t.decimals());
        n = t.name();
        s = t.symbol();
    }

    function fillStoreRatesFromBytes(bytes memory result, uint256 nCoin, uint256[] storage rates) internal pure {
        for (uint256 i = 0; i < nCoin && (i + 1) * 32 <= result.length; i++) {
            uint256 val;
            assembly {
                val := mload(add(result, add(32, mul(i, 32))))
            }
            rates[i] = val;
        }
    }
}

library CurveFactoryLib {
    function curveStablePoolInfoNgByMeta(CurveFactoryRequest calldata params)
        private
        view
        returns (CurveStableResponseV3 memory response)
    {
        ICurveStablePool pool = ICurveStablePool(params.pool);
        ICurveMetaRegistry metaRegistry = ICurveMetaRegistry(params.metaRegistry);
        bool isMetaPool = metaRegistry.is_meta(params.pool);
        uint256 nCoins = metaRegistry.get_n_coins(params.pool);
        address[8] memory coins = metaRegistry.get_coins(params.pool);
        uint256[8] memory balances = metaRegistry.get_balances(params.pool);
        uint256[] memory rates = pool.stored_rates();

        response.tokens = new address[](nCoins);
        response.balances = new uint256[](nCoins);
        response.names = new string[](nCoins);
        response.symbols = new string[](nCoins);
        response.decimals = new uint256[](nCoins);
        response.assetTypes = new uint256[](nCoins);
        response.storeRates = new uint256[](nCoins);

        for (uint256 i = 0; i < nCoins; i++) {
            address token = coins[i];
            response.tokens[i] = token;
            response.balances[i] = balances[i];
            response.storeRates[i] = rates[i];
            if (token != CurvePoolLib.NATIVE_TOKEN) {
                (response.decimals[i], response.names[i], response.symbols[i]) =
                    CurvePoolLib.getNonNativeTokenInfo(token);
            } else {
                response.tokens[i] = address(0);
                response.decimals[i] = 18;
                response.names[i] = "Ether";
                response.symbols[i] = "ETH";
            }
        }

        if (isMetaPool) {
            address lpToken = metaRegistry.get_lp_token(params.pool);
            address baseAddr = metaRegistry.get_base_pool(params.pool);
            response.metaPool.basePoolAddr = baseAddr;

            uint256 baseN = metaRegistry.get_n_coins(baseAddr);
            response.metaPool.nCoins = baseN;

            address[8] memory baseCoins = metaRegistry.get_coins(baseAddr);
            uint256[8] memory baseBalances = metaRegistry.get_balances(baseAddr);

            ICurveStablePool basePool = ICurveStablePool(baseAddr);
            response.metaPool.ng = false;
            try basePool.D_ma_time() returns (uint256) {
                response.metaPool.ng = true;
            } catch {
                response.metaPool.ng = false;
            }

            response.metaPool.balances = new uint256[](baseN);
            response.metaPool.decimals = new uint256[](baseN);
            response.metaPool.StoredRates = new uint256[](baseN);
            response.metaPool.tokens = new address[](baseN);
            response.metaPool.names = new string[](baseN);
            response.metaPool.symbols = new string[](baseN);

            for (uint256 i = 0; i < baseN; i++) {
                address token = baseCoins[i];
                response.metaPool.balances[i] = baseBalances[i];
                response.metaPool.tokens[i] = token;

                if (token != CurvePoolLib.NATIVE_TOKEN) {
                    IERC20 tokenContract = IERC20(token);
                    response.metaPool.decimals[i] = uint256(tokenContract.decimals());
                    response.metaPool.names[i] = tokenContract.name();
                    response.metaPool.symbols[i] = tokenContract.symbol();
                } else {
                    response.metaPool.decimals[i] = 18;
                    response.metaPool.names[i] = "Ether";
                    response.metaPool.symbols[i] = "ETH";
                    response.metaPool.tokens[i] = address(0);
                }
            }

            response.metaPool.lpToken = lpToken;
            response.metaPool.fee = basePool.fee();
            response.metaPool.totalSupply = IERC20(lpToken).totalSupply();

            try basePool.future_A_time() returns (uint256 futureATime) {
                response.metaPool.futureATime = futureATime;
            } catch {
                response.metaPool.futureATime = 0;
            }

            try basePool.future_A() returns (uint256 futureA) {
                response.metaPool.futureA = futureA;
            } catch {
                response.metaPool.futureA = 0;
            }

            try basePool.initial_A_time() returns (uint256 initialATime) {
                response.metaPool.initialATime = initialATime;
            } catch {
                response.metaPool.initialATime = 0;
            }

            try basePool.initial_A() returns (uint256 initialA) {
                response.metaPool.initialA = initialA;
            } catch {
                response.metaPool.initialA = 0;
            }

            if (response.metaPool.ng) {
                response.metaPool.StoredRates = basePool.stored_rates();
                response.metaPool.OffPegFeeMultiplier = basePool.offpeg_fee_multiplier();
            }
        } else {
            address[10] memory handle = metaRegistry.get_registry_handlers_from_pool(params.pool);
            address poolFactory = metaRegistry.get_base_registry(handle[0]);
            ICurveStableFactory factoryNg = ICurveStableFactory(poolFactory);
            response.assetTypes = factoryNg.get_pool_asset_types(params.pool);

            response.metaPool.balances = new uint256[](0);
            response.metaPool.decimals = new uint256[](0);
            response.metaPool.tokens = new address[](0);
            response.metaPool.names = new string[](0);
            response.metaPool.symbols = new string[](0);
            response.metaPool.StoredRates = new uint256[](0);
        }
        response.blockNumber = block.number;
        response.isMeta = isMetaPool;
        response.nCoins = nCoins;
        response.fee = pool.fee();
        response.adminFee = pool.admin_fee();
        response.offPegFeeMultiplier = pool.offpeg_fee_multiplier();

        try pool.future_A_time() returns (uint256 futureATime) {
            response.futureATime = futureATime;
        } catch {
            response.futureATime = 0;
        }

        try pool.future_A() returns (uint256 futureA) {
            response.futureA = futureA;
        } catch {
            response.futureA = 0;
        }

        try pool.initial_A_time() returns (uint256 initialATime) {
            response.initialATime = initialATime;
        } catch {
            response.initialATime = 0;
        }

        try pool.initial_A() returns (uint256 initialA) {
            response.initialA = initialA;
        } catch {
            response.initialA = 0;
        }

        return response;
    }

    function curveStablePoolInfoV1ByMeta(CurveFactoryRequest calldata params)
        private
        view
        returns (CurveStableResponseV3 memory response)
    {
        ICurveStablePool pool = ICurveStablePool(params.pool);
        response.blockNumber = block.number;
        ICurveMetaRegistry metaRegistry = ICurveMetaRegistry(params.metaRegistry);
        bool isMetaPool = metaRegistry.is_meta(params.pool);
        response.isMeta = isMetaPool;
        uint256 nCoin = metaRegistry.get_n_coins(params.pool);
        response.nCoins = nCoin;

        response.tokens = new address[](nCoin);
        response.balances = new uint256[](nCoin);
        response.names = new string[](nCoin);
        response.symbols = new string[](nCoin);
        response.decimals = new uint256[](nCoin);
        response.assetTypes = new uint256[](nCoin);
        response.storeRates = new uint256[](nCoin);
        address[8] memory coins = metaRegistry.get_coins(params.pool);
        uint256[8] memory balances = metaRegistry.get_balances(params.pool);

        for (uint256 i = 0; i < nCoin; i++) {
            address token = coins[i];
            response.balances[i] = balances[i];
            if (token != CurvePoolLib.NATIVE_TOKEN) {
                response.tokens[i] = token;
                (response.decimals[i], response.names[i], response.symbols[i]) =
                    CurvePoolLib.getNonNativeTokenInfo(token);
            } else {
                response.decimals[i] = 18;
                response.names[i] = "Ether";
                response.symbols[i] = "ETH";
                response.tokens[i] = address(0);
            }
        }

        bytes memory callData = abi.encodeWithSignature("stored_rates()");
        (bool success, bytes memory result) = params.pool.staticcall(callData);

        if (success && result.length >= 32) {
            CurvePoolLib.fillStoreRatesFromBytes(result, nCoin, response.storeRates);
        } else {
            for (uint256 i = 0; i < nCoin; i++) {
                if (response.decimals[i] <= 36) {
                    response.storeRates[i] = 10 ** (36 - response.decimals[i]);
                } else {
                    response.storeRates[i] = 1;
                }
            }
        }

        if (isMetaPool) {
            address lpToken = metaRegistry.get_lp_token(params.pool);
            address baseAddr = metaRegistry.get_base_pool(params.pool);
            response.metaPool.basePoolAddr = baseAddr;
            ICurveStablePool basePool = ICurveStablePool(baseAddr);
            uint256 baseN = metaRegistry.get_n_coins(baseAddr);
            uint256[8] memory baseBalances = metaRegistry.get_balances(baseAddr);
            address[8] memory baseCoins = metaRegistry.get_coins(baseAddr);
            response.metaPool.balances = new uint256[](baseN);
            response.metaPool.decimals = new uint256[](baseN);
            response.metaPool.tokens = new address[](baseN);
            response.metaPool.names = new string[](baseN);
            response.metaPool.symbols = new string[](baseN);

            for (uint256 i = 0; i < baseN; i++) {
                address token = baseCoins[i];
                response.metaPool.balances[i] = baseBalances[i];
                response.metaPool.tokens[i] = token;

                if (token != CurvePoolLib.NATIVE_TOKEN) {
                    IERC20 tokenContract = IERC20(token);
                    response.metaPool.decimals[i] = uint256(tokenContract.decimals());
                    response.metaPool.names[i] = tokenContract.name();
                    response.metaPool.symbols[i] = tokenContract.symbol();
                } else {
                    response.metaPool.decimals[i] = 18;
                    response.metaPool.names[i] = "Ether";
                    response.metaPool.symbols[i] = "ETH";
                    response.metaPool.tokens[i] = address(0);
                }
            }
            response.metaPool.nCoins = baseN;
            response.metaPool.lpToken = lpToken;
            response.metaPool.fee = basePool.fee();
            response.metaPool.totalSupply = IERC20(lpToken).totalSupply();

            try basePool.future_A_time() returns (uint256 futureATime) {
                response.metaPool.futureATime = futureATime;
            } catch {
                response.metaPool.futureATime = 0;
            }

            try basePool.future_A() returns (uint256 futureA) {
                response.metaPool.futureA = futureA;
            } catch {
                response.metaPool.futureA = 0;
            }

            try basePool.initial_A_time() returns (uint256 initialATime) {
                response.metaPool.initialATime = initialATime;
            } catch {
                response.metaPool.initialATime = 0;
            }

            try basePool.initial_A() returns (uint256 initialA) {
                response.metaPool.initialA = initialA;
            } catch {
                response.metaPool.initialA = 0;
            }
        } else {
            response.metaPool.balances = new uint256[](0);
            response.metaPool.decimals = new uint256[](0);
            response.metaPool.tokens = new address[](0);
            response.metaPool.names = new string[](0);
            response.metaPool.symbols = new string[](0);
            response.metaPool.StoredRates = new uint256[](0);
        }

        response.fee = pool.fee();
        response.adminFee = pool.admin_fee();

        try pool.offpeg_fee_multiplier() returns (uint256 offPegFee) {
            response.offPegFeeMultiplier = offPegFee;
        } catch {
            response.offPegFeeMultiplier = 0;
        }

        try pool.future_A_time() returns (uint256 futureATime) {
            response.futureATime = futureATime;
        } catch {
            response.futureATime = 0;
        }

        try pool.future_A() returns (uint256 futureA) {
            response.futureA = futureA;
        } catch {
            response.futureA = 0;
        }

        try pool.initial_A_time() returns (uint256 initialATime) {
            response.initialATime = initialATime;
        } catch {
            response.initialATime = 0;
        }

        try pool.initial_A() returns (uint256 initialA) {
            response.initialA = initialA;
        } catch {
            response.initialA = 0;
        }

        return response;
    }

    function curveStablePoolInfoV3(CurveFactoryRequest calldata params)
        internal
        view
        returns (CurveStableResponseV3 memory response)
    {
        if (params.dex == Dex.CURVE_STABLE_NG) {
            response = curveStablePoolInfoNgByMeta(params);
        } else {
            response = curveStablePoolInfoV1ByMeta(params);
        }
        ICurveStablePool pool = ICurveStablePool(params.pool);
        response.aPrecision = 1;
        try pool.A_precise() returns (uint256 aPrecise) {
            try pool.A() returns (uint256 a) {
                if (a > 0) {
                    response.aPrecision = aPrecise / a;
                }
            } catch {}
        } catch {}

        uint256 nCoins = response.nCoins;
        response.actualBalances = new uint256[](nCoins);
        for (uint256 i = 0; i < nCoins; i++) {
            address token = response.tokens[i];
            if (token != address(0) && token != CurvePoolLib.NATIVE_TOKEN) {
                IERC20 tokenContract = IERC20(token);
                response.actualBalances[i] = tokenContract.balanceOf(params.pool);
            } else {
                response.actualBalances[i] = 0;
            }
        }

        return response;
    }

    function curveCryptoPoolInfoV2(CurveFactoryRequest calldata params)
        internal
        view
        returns (CurveCryptoResponseV2 memory response)
    {
        ICurveCryptoPool pool = ICurveCryptoPool(params.pool);
        ICurveMetaRegistry metaRegistry = ICurveMetaRegistry(params.metaRegistry);
        uint256 nCoins = metaRegistry.get_n_coins(params.pool);
        address[8] memory tempTokens = metaRegistry.get_coins(params.pool);
        uint256[8] memory balances = metaRegistry.get_balances(params.pool);

        response.nCoins = nCoins;
        response.blockNumber = block.number;

        response.tokens = new address[](nCoins);
        response.decimals = new uint256[](nCoins);
        response.balances = new uint256[](nCoins);
        response.names = new string[](nCoins);
        response.symbols = new string[](nCoins);

        for (uint256 i = 0; i < nCoins; i++) {
            response.tokens[i] = tempTokens[i];
            response.balances[i] = balances[i];
            if (tempTokens[i] != CurvePoolLib.NATIVE_TOKEN) {
                (response.decimals[i], response.names[i], response.symbols[i]) =
                    CurvePoolLib.getNonNativeTokenInfo(tempTokens[i]);
            } else {
                response.decimals[i] = 18;
                response.names[i] = "Ether";
                response.symbols[i] = "ETH";
                response.tokens[i] = address(0);
            }
        }

        response.initialAGamma = pool.initial_A_gamma();
        response.futureAGamma = pool.future_A_gamma();
        response.initialAGammaTime = pool.initial_A_gamma_time();
        response.futureAGammaTime = pool.future_A_gamma_time();

        response.priceScales = new uint256[](nCoins - 1);
        if (nCoins == 2) {
            response.priceScales[0] = pool.price_scale();
        } else {
            for (uint256 i = 0; i < nCoins - 1; i++) {
                response.priceScales[i] = pool.price_scale(i);
            }
        }

        response.D = pool.D();
        response.feeGamma = pool.fee_gamma();
        response.midFee = pool.mid_fee();
        response.outFee = pool.out_fee();

        response.isKilled = false;
        if (params.dex == Dex.CURVE_CRYPTO) {
            (bool success, bytes memory data) = address(pool).staticcall(abi.encodeWithSignature("is_killed()"));
            if (success && data.length == 32) {
                response.isKilled = abi.decode(data, (bool));
            }
        }

        response.actualBalances = new uint256[](nCoins);
        for (uint256 i = 0; i < nCoins; i++) {
            address token = response.tokens[i];
            if (token != address(0) && token != CurvePoolLib.NATIVE_TOKEN) {
                IERC20 tokenContract = IERC20(token);
                response.actualBalances[i] = tokenContract.balanceOf(params.pool);
            } else {
                response.actualBalances[i] = 0;
            }
        }

        response.isStableMath = false;
        if (nCoins == 2) {
            (bool mathSuccess, bytes memory mathData) = address(pool).staticcall(abi.encodeWithSignature("MATH()"));
            if (mathSuccess && mathData.length == 32) {
                address mathAddr = abi.decode(mathData, (address));
                if (mathAddr != address(0)) {
                    bytes memory probeInput = abi.encodeWithSelector(
                        bytes4(0x29fcfcf2),
                        uint256(400000),
                        uint256(1e14),
                        uint256(1e18),
                        uint256(1e18),
                        uint256(2e18),
                        uint256(0)
                    );
                    (bool newtonSuccess,) = mathAddr.staticcall(probeInput);
                    response.isStableMath = !newtonSuccess;
                }
            }
        }

        return response;
    }
}