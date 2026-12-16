// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

struct CurveFactoryRequest {
    address pool;
}

struct CurveFilterResponseV2 {
    address factory;
    bool isStable;
}

struct CurveStableResponseV3 {
    address factory;
    uint256 A;
    uint256 fee;
}

struct CurveCryptoResponseV2 {
    address factory;
    uint256 A;
    uint256 gamma;
}

struct CurveBaseInfoResponse {
    address factory;
    uint256 coinCount;
}

interface ICurveStableReader {
    function curveBaseInfo(CurveFactoryRequest calldata params) external view returns (CurveBaseInfoResponse memory response);
    function curveFactory(CurveFactoryRequest calldata params) external view returns (address);
    function curveStableFactoryV2(CurveFactoryRequest calldata params) external view returns (CurveFilterResponseV2 memory response);
    function curveStablePoolInfoV3(CurveFactoryRequest calldata params) external view returns (CurveStableResponseV3 memory response);
    function curveCryptoPoolInfoV2(CurveFactoryRequest calldata params) external view returns (CurveCryptoResponseV2 memory response);
}