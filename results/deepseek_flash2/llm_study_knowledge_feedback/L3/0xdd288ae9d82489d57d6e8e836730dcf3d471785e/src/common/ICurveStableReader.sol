// SPDX-License-Identifier: UNLICENSED

interface ICurveStableReader {

   function curveBaseInfo(address pool) external view returns (address factory, address basePool);
   //判断pool是否属于curve协议，并返回对应的factory地址
   function curveFactory(address pool) external view returns (address);
   //curve stable需要过滤的条件较多，合并一起，不仅返回factory还返回了其他判断条件
   function curveStableFactoryV2(address pool) external view returns (address factory, bool isStable, bool isMeta, bool isUnderlying);
   //稳定币池子信息
   function curveStablePoolInfoV3(address pool) external view returns (address factory, address basePool, address lpToken, uint64 nCoins, uint64[] memory decimals);
   //非稳定币池子信息
   function curveCryptoPoolInfoV2(address pool) external view returns (address factory, address lpToken, uint64 nCoins, uint64[] memory decimals);
}