// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {CurveFactoryRequest, Dex} from "../../types/request.sol";
import {CurveFilterResponseV2, CurveBaseInfoResponse} from "../../types/response.sol";
import {CurveStablePool} from "../../abis/curve_stable_pool.sol";
import {CurveStableFactory} from "../../abis/curve_stable_factory.sol";
import {CurveMetaRegistry} from "../../abis/curve_meta_registry.sol";

/// @dev Curve 稳定读：代币辅助 + curveBaseInfo / curveFactory / curveStableFactoryV2
library CurvePoolLib {
    address internal constant NATIVE_TOKEN = address(0);

    function getNonNativeTokenInfo(address token)
        internal
        view
        returns (uint256 decimals, string memory name, string memory symbol)
    {
        // Direct interface calls without contract type
        (bool successDecimals, bytes memory dataDecimals) = token.call(abi.encodeWithSignature("decimals()"));
        if (successDecimals && dataDecimals.length >= 32) {
            decimals = abi.decode(dataDecimals, (uint256));
        } else {
            decimals = 0;
        }

        (bool successName, bytes memory dataName) = token.call(abi.encodeWithSignature("name()"));
        if (successName && dataName.length >= 32) {
            name = abi.decode(dataName, (string));
        } else {
            name = "";
        }

        (bool successSymbol, bytes memory dataSymbol) = token.call(abi.encodeWithSignature("symbol()"));
        if (successSymbol && dataSymbol.length >= 32) {
            symbol = abi.decode(dataSymbol, (string));
        } else {
            symbol = "";
        }
    }

    function fillStoreRatesFromBytes(bytes memory result, uint256 nCoins, uint256[] memory storeRates) internal pure {
        if (result.length < 32) return;
        uint256 rateCount = result.length / 32;
        for (uint256 i = 0; i < nCoins && i < rateCount; i++) {
            uint256 rate;
            // Extract 32-byte word at offset (i+1)*32 from result
            bytes memory word = new bytes(32);
            for (uint256 j = 0; j < 32; j++) {
                word[j] = result[(i + 1) * 32 + j];
            }
            rate = abi.decode(word, (uint256));
            storeRates[i] = rate;
        }
    }

    function curveBaseInfo(CurveFactoryRequest calldata params) internal view returns (CurveBaseInfoResponse memory response) {
        response.isRegistered = false;
        response.isMeta = false;
        response.nCoins = 0;
        response.baseNCoins = 0;
        address metaRegistryAddr = params.metaRegistry;
        (bool success, bytes memory data) = metaRegistryAddr.call(abi.encodeWithSignature("is_registered(address)", params.pool));
        if (success && data.length >= 32) {
            bool registry = abi.decode(data, (bool));
            if (registry) {
                response.isRegistered = registry;
                (bool successN, bytes memory dataN) = metaRegistryAddr.call(abi.encodeWithSignature("get_n_coins(address)", params.pool));
                if (successN && dataN.length >= 32) {
                    uint256 nCoins = abi.decode(dataN, (uint256));
                    response.nCoins = nCoins;
                }
                (bool successM, bytes memory dataM) = metaRegistryAddr.call(abi.encodeWithSignature("is_meta(address)", params.pool));
                if (successM && dataM.length >= 32) {
                    bool meta = abi.decode(dataM, (bool));
                    if (meta) {
                        response.isMeta = true;
                        (bool successB, bytes memory dataB) = metaRegistryAddr.call(abi.encodeWithSignature("get_base_pool(address)", params.pool));
                        if (successB && dataB.length >= 32) {
                            address basePool = abi.decode(dataB, (address));
                            (bool successBN, bytes memory dataBN) = metaRegistryAddr.call(abi.encodeWithSignature("get_n_coins(address)", basePool));
                            if (successBN && dataBN.length >= 32) {
                                uint256 baseNCoins = abi.decode(dataBN, (uint256));
                                response.baseNCoins = baseNCoins;
                            }
                        }
                    }
                }
            }
        }
        return response;
    }

    function curveFactory(CurveFactoryRequest calldata params) internal view returns (address) {
        address metaRegistryAddr = params.metaRegistry;
        (bool success, bytes memory data) = metaRegistryAddr.call(abi.encodeWithSignature("is_registered(address)", params.pool));
        if (!success || data.length < 32) {
            return address(0);
        }
        bool isRegistered = abi.decode(data, (bool));
        if (!isRegistered) {
            return address(0);
        }
        (bool successR, bytes memory dataR) = metaRegistryAddr.call(abi.encodeWithSignature("get_registry_handlers_from_pool(address)", params.pool));
        if (!successR || dataR.length < 32) {
            return address(0);
        }
        address[10] memory registries = abi.decode(dataR, (address[10]));
        if (registries[0] == address(0)) {
            return address(0);
        } else {
            (bool successB, bytes memory dataB) = metaRegistryAddr.call(abi.encodeWithSignature("get_base_registry(address)", registries[0]));
            if (successB && dataB.length >= 32) {
                return abi.decode(dataB, (address));
            }
            return address(0);
        }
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
        address metaRegistryAddr = params.metaRegistry;

        bool registry;
        (bool successReg, bytes memory dataReg) = metaRegistryAddr.call(abi.encodeWithSignature("is_registered(address)", params.pool));
        if (successReg && dataReg.length >= 32) {
            registry = abi.decode(dataReg, (bool));
        } else {
            registry = false;
        }
        if (registry) {
            response.isRegistered = true;
            (bool successN, bytes memory dataN) = metaRegistryAddr.call(abi.encodeWithSignature("get_n_coins(address)", params.pool));
            if (successN && dataN.length >= 32) {
                uint256 nCoins = abi.decode(dataN, (uint256));
                response.nCoins = nCoins;
            }
            (bool successM, bytes memory dataM) = metaRegistryAddr.call(abi.encodeWithSignature("is_meta(address)", params.pool));
            if (successM && dataM.length >= 32) {
                bool meta = abi.decode(dataM, (bool));
                if (meta) {
                    response.isMeta = true;
                    (bool successB, bytes memory dataB) = metaRegistryAddr.call(abi.encodeWithSignature("get_base_pool(address)", params.pool));
                    if (successB && dataB.length >= 32) {
                        address basePool = abi.decode(dataB, (address));
                        (bool successBN, bytes memory dataBN) = metaRegistryAddr.call(abi.encodeWithSignature("get_n_coins(address)", basePool));
                        if (successBN && dataBN.length >= 32) {
                            uint256 baseNCoins = abi.decode(dataBN, (uint256));
                            response.baseNCoins = baseNCoins;
                        }
                    }
                }
            }

            (bool successH, bytes memory dataH) = metaRegistryAddr.call(abi.encodeWithSignature("get_registry_handlers_from_pool(address)", params.pool));
            address[10] memory registryHandler;
            if (successH && dataH.length >= 32) {
                registryHandler = abi.decode(dataH, (address[10]));
            }
            address baseRegistry = address(0);
            if (registryHandler[0] != address(0)) {
                (bool successBR, bytes memory dataBR) = metaRegistryAddr.call(abi.encodeWithSignature("get_base_registry(address)", registryHandler[0]));
                if (successBR && dataBR.length >= 32) {
                    baseRegistry = abi.decode(dataBR, (address));
                }
            }

            if (Dex.CURVE_STABLE_NG == params.dex) {
                if (baseRegistry != address(0)) {
                    (bool successAT, bytes memory dataAT) = baseRegistry.call(abi.encodeWithSignature("get_pool_asset_types(address)", params.pool));
                    if (successAT && dataAT.length >= 32) {
                        response.assetTypes = abi.decode(dataAT, (uint256[]));
                    }
                }
            } else {
                (bool successC, bytes memory dataC) = metaRegistryAddr.call(abi.encodeWithSignature("get_coins(address)", params.pool));
                (bool successUC, bytes memory dataUC) = metaRegistryAddr.call(abi.encodeWithSignature("get_underlying_coins(address)", params.pool));
                if (successC && dataC.length >= 32 && successUC && dataUC.length >= 32) {
                    address[8] memory coins = abi.decode(dataC, (address[8]));
                    address[8] memory underlyingCoins = abi.decode(dataUC, (address[8]));
                    for (uint256 i = 0; i < response.nCoins; i++) {
                        if (coins[i] != underlyingCoins[i]) {
                            response.isLeading = true;
                            break;
                        }
                    }
                }
            }
            response.factory = baseRegistry;

            (bool successO, bytes memory dataO) = params.pool.call(abi.encodeWithSignature("oracle()"));
            if (successO && dataO.length >= 32) {
                address oracleAddr = abi.decode(dataO, (address));
                if (oracleAddr != address(0)) {
                    response.oracle = oracleAddr;
                }
            }
        }

        if (response.isRegistered) {
            response.storeRates = new uint256[](response.nCoins);
            bytes memory callData = abi.encodeWithSignature("stored_rates()");
            (bool success, bytes memory result) = params.pool.call(callData);

            if (success && result.length >= 32) {
                fillStoreRatesFromBytes(result, response.nCoins, response.storeRates);
            }
        }
        return response;
    }
}