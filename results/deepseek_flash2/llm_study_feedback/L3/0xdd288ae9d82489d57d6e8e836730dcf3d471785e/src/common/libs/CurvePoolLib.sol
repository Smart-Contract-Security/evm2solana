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
        if (successName && dataName.length >= 64) {
            name = abi.decode(dataName, (string));
        } else {
            name = "";
        }

        (bool successSymbol, bytes memory dataSymbol) = token.call(abi.encodeWithSignature("symbol()"));
        if (successSymbol && dataSymbol.length >= 64) {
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
            // Read directly from bytes memory without assembly
            bytes32 word;
            // Extract word from bytes memory using slice
            bytes memory slice = new bytes(32);
            for (uint256 j = 0; j < 32; j++) {
                slice[j] = result[(i + 1) * 32 + j];
            }
            word = bytes32(slice);
            rate = uint256(word);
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
                (bool successNCoins, bytes memory dataNCoins) = metaRegistryAddr.call(abi.encodeWithSignature("get_n_coins(address)", params.pool));
                if (successNCoins && dataNCoins.length >= 32) {
                    uint256 nCoins = abi.decode(dataNCoins, (uint256));
                    response.nCoins = nCoins;
                }
                (bool successMeta, bytes memory dataMeta) = metaRegistryAddr.call(abi.encodeWithSignature("is_meta(address)", params.pool));
                if (successMeta && dataMeta.length >= 32) {
                    bool meta = abi.decode(dataMeta, (bool));
                    if (meta) {
                        response.isMeta = true;
                        (bool successBasePool, bytes memory dataBasePool) = metaRegistryAddr.call(abi.encodeWithSignature("get_base_pool(address)", params.pool));
                        if (successBasePool && dataBasePool.length >= 32) {
                            address basePool = abi.decode(dataBasePool, (address));
                            (bool successBaseNCoins, bytes memory dataBaseNCoins) = metaRegistryAddr.call(abi.encodeWithSignature("get_n_coins(address)", basePool));
                            if (successBaseNCoins && dataBaseNCoins.length >= 32) {
                                uint256 baseNCoins = abi.decode(dataBaseNCoins, (uint256));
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

        (bool successRegistries, bytes memory dataRegistries) = metaRegistryAddr.call(abi.encodeWithSignature("get_registry_handlers_from_pool(address)", params.pool));
        if (!successRegistries || dataRegistries.length < 32) {
            return address(0);
        }
        address[10] memory registries = abi.decode(dataRegistries, (address[10]));
        if (registries[0] == address(0)) {
            return address(0);
        } else {
            (bool successBaseRegistry, bytes memory dataBaseRegistry) = metaRegistryAddr.call(abi.encodeWithSignature("get_base_registry(address)", registries[0]));
            if (successBaseRegistry && dataBaseRegistry.length >= 32) {
                return abi.decode(dataBaseRegistry, (address));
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

        (bool successRegistry, bytes memory dataRegistry) = metaRegistryAddr.call(abi.encodeWithSignature("is_registered(address)", params.pool));
        bool registry = successRegistry && dataRegistry.length >= 32 && abi.decode(dataRegistry, (bool));
        if (registry) {
            response.isRegistered = true;
            (bool successNCoins, bytes memory dataNCoins) = metaRegistryAddr.call(abi.encodeWithSignature("get_n_coins(address)", params.pool));
            if (successNCoins && dataNCoins.length >= 32) {
                uint256 nCoins = abi.decode(dataNCoins, (uint256));
                response.nCoins = nCoins;
            }
            (bool successMeta, bytes memory dataMeta) = metaRegistryAddr.call(abi.encodeWithSignature("is_meta(address)", params.pool));
            if (successMeta && dataMeta.length >= 32) {
                bool meta = abi.decode(dataMeta, (bool));
                if (meta) {
                    response.isMeta = true;
                    (bool successBasePool, bytes memory dataBasePool) = metaRegistryAddr.call(abi.encodeWithSignature("get_base_pool(address)", params.pool));
                    if (successBasePool && dataBasePool.length >= 32) {
                        address basePool = abi.decode(dataBasePool, (address));
                        (bool successBaseNCoins, bytes memory dataBaseNCoins) = metaRegistryAddr.call(abi.encodeWithSignature("get_n_coins(address)", basePool));
                        if (successBaseNCoins && dataBaseNCoins.length >= 32) {
                            uint256 baseNCoins = abi.decode(dataBaseNCoins, (uint256));
                            response.baseNCoins = baseNCoins;
                        }
                    }
                }
            }

            (bool successHandlers, bytes memory dataHandlers) = metaRegistryAddr.call(abi.encodeWithSignature("get_registry_handlers_from_pool(address)", params.pool));
            if (successHandlers && dataHandlers.length >= 32) {
                address[10] memory registryHandler = abi.decode(dataHandlers, (address[10]));
                (bool successBaseRegistry, bytes memory dataBaseRegistry) = metaRegistryAddr.call(abi.encodeWithSignature("get_base_registry(address)", registryHandler[0]));
                if (successBaseRegistry && dataBaseRegistry.length >= 32) {
                    address baseRegistry = abi.decode(dataBaseRegistry, (address));
                    response.factory = baseRegistry;

                    if (Dex.CURVE_STABLE_NG == params.dex) {
                        (bool successAssetTypes, bytes memory dataAssetTypes) = baseRegistry.call(abi.encodeWithSignature("get_pool_asset_types(address)", params.pool));
                        if (successAssetTypes && dataAssetTypes.length >= 32) {
                            response.assetTypes = abi.decode(dataAssetTypes, (uint256[]));
                        }
                    } else {
                        (bool successCoins, bytes memory dataCoins) = metaRegistryAddr.call(abi.encodeWithSignature("get_coins(address)", params.pool));
                        (bool successUnderlyingCoins, bytes memory dataUnderlyingCoins) = metaRegistryAddr.call(abi.encodeWithSignature("get_underlying_coins(address)", params.pool));
                        if (successCoins && dataCoins.length >= 32 && successUnderlyingCoins && dataUnderlyingCoins.length >= 32) {
                            address[8] memory coins = abi.decode(dataCoins, (address[8]));
                            address[8] memory underlyingCoins = abi.decode(dataUnderlyingCoins, (address[8]));
                            for (uint256 i = 0; i < response.nCoins; i++) {
                                if (coins[i] != underlyingCoins[i]) {
                                    response.isLeading = true;
                                    break;
                                }
                            }
                        }
                    }

                    (bool successOracle, bytes memory dataOracle) = params.pool.call(abi.encodeWithSignature("oracle()"));
                    if (successOracle && dataOracle.length >= 32) {
                        address oracleAddr = abi.decode(dataOracle, (address));
                        if (oracleAddr != address(0)) {
                            response.oracle = oracleAddr;
                        }
                    }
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