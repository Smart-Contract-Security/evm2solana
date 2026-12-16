// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {CurveFactoryRequest} from "../types/request.sol";
import {CurveFilterResponseV2, CurveStableResponseV3, CurveCryptoResponseV2, CurveBaseInfoResponse} from "../types/response.sol";

interface ICurveStableReader {
    function curveBaseInfo(CurveFactoryRequest calldata params) external view returns (CurveBaseInfoResponse memory response);
    function curveFactory(CurveFactoryRequest calldata params) external view returns (address);
    function curveStableFactoryV2(CurveFactoryRequest calldata params) external view returns (CurveFilterResponseV2 memory response);
    function curveStablePoolInfoV3(CurveFactoryRequest calldata params) external view returns (CurveStableResponseV3 memory response);
    function curveCryptoPoolInfoV2(CurveFactoryRequest calldata params) external view returns (CurveCryptoResponseV2 memory response);
}

library CurvePoolLib {
    function curveBaseInfo(CurveFactoryRequest calldata) internal pure returns (CurveBaseInfoResponse memory response) {
        return response;
    }

    function curveFactory(CurveFactoryRequest calldata) internal pure returns (address) {
        return address(0);
    }

    function curveStableFactoryV2(CurveFactoryRequest calldata) internal pure returns (CurveFilterResponseV2 memory response) {
        return response;
    }
}

library CurveFactoryLib {
    function curveStablePoolInfoV3(CurveFactoryRequest calldata) internal pure returns (CurveStableResponseV3 memory response) {
        return response;
    }

    function curveCryptoPoolInfoV2(CurveFactoryRequest calldata) internal pure returns (CurveCryptoResponseV2 memory response) {
        return response;
    }
}

@program_id("11111111111111111111111111111111")
contract CurveStableReader is ICurveStableReader {
    function curveBaseInfo(CurveFactoryRequest calldata params) external view override returns (CurveBaseInfoResponse memory response) {
        return CurvePoolLib.curveBaseInfo(params);
    }

    function curveFactory(CurveFactoryRequest calldata params) external view override returns (address) {
        return CurvePoolLib.curveFactory(params);
    }

    function curveStableFactoryV2(CurveFactoryRequest calldata params)
        external
        view
        override
        returns (CurveFilterResponseV2 memory response)
    {
        return CurvePoolLib.curveStableFactoryV2(params);
    }

    function curveStablePoolInfoV3(CurveFactoryRequest calldata params)
        external
        view
        override
        returns (CurveStableResponseV3 memory response)
    {
        return CurveFactoryLib.curveStablePoolInfoV3(params);
    }

    function curveCryptoPoolInfoV2(CurveFactoryRequest calldata params)
        external
        view
        override
        returns (CurveCryptoResponseV2 memory response)
    {
        return CurveFactoryLib.curveCryptoPoolInfoV2(params);
    }
}