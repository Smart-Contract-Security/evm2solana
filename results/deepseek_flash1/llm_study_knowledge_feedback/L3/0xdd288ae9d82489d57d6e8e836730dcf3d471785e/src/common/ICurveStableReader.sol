// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

struct CurveFactoryRequest {
    address pool;
    address basePool;
}

struct CurveBaseInfoResponse {
    address factory;
    bool isCurve;
    address basePool;
    uint8 poolType;
}

struct CurveFilterResponseV2 {
    address factory;
    bool isCurve;
    bool isStable;
    bool isMeta;
    bool isLending;
    bool isV2;
    address basePool;
}

struct CurveStableResponseV3 {
    address factory;
    bool isCurve;
    bool isStable;
    bool isMeta;
    bool isLending;
    bool isV2;
    address basePool;
    uint256 A;
    uint256 fee;
    uint256 adminFee;
    uint256 virtualPrice;
    uint256 totalSupply;
    address[8] coins;
    uint256[8] balances;
}

struct CurveCryptoResponseV2 {
    address factory;
    bool isCurve;
    bool isStable;
    bool isMeta;
    bool isLending;
    bool isV2;
    address basePool;
    uint256 A;
    uint256 gamma;
    uint256 fee;
    uint256 adminFee;
    uint256 virtualPrice;
    uint256 totalSupply;
    address[8] coins;
    uint256[8] balances;
}

interface ICurveStableReader {

   function curveBaseInfo(CurveFactoryRequest calldata params) external view returns (CurveBaseInfoResponse memory response);
   //判断pool是否属于curve协议，并返回对应的factory地址
   function curveFactory(CurveFactoryRequest calldata params) external view returns (address);
   //curve stable需要过滤的条件较多，合并一起，不仅返回factory还返回了其他判断条件
   function curveStableFactoryV2(CurveFactoryRequest calldata params) external view returns (CurveFilterResponseV2 memory response);
   //稳定币池子信息
   function curveStablePoolInfoV3(CurveFactoryRequest calldata params) external view returns (CurveStableResponseV3 memory response);
   //非稳定币池子信息
   function curveCryptoPoolInfoV2(CurveFactoryRequest calldata params) external view returns (CurveCryptoResponseV2 memory response);
}