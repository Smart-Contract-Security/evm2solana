// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.4;

interface CurveCryptoPool {
    function token() external view returns (address);
    function coins(uint256 i) external view returns (address);
    function balances(uint256 i) external view returns (uint256);
    
    function A() external view returns (uint256);
    function gamma() external view returns (uint256);
    function D() external view returns (uint256);
    
    function initial_A_gamma() external view returns (uint256);
    function future_A_gamma() external view returns (uint256);
    function initial_A_gamma_time() external view returns (uint256);
    function future_A_gamma_time() external view returns (uint256);
    
    function price_scale_0() external view returns (uint256);
    function price_scale(uint256 k) external view returns (uint256);
    function price_oracle(uint256 k) external view returns (uint256);
    function virtual_price() external view returns (uint256);
    
    function fee() external view returns (uint256);
    function mid_fee() external view returns (uint256);
    function out_fee() external view returns (uint256);
    function admin_fee() external view returns (uint256);
    function fee_gamma() external view returns (uint256);
    function future_fee_gamma() external view returns (uint256);

    function allowed_extra_profit() external view returns (uint256);
    function adjustment_step() external view returns (uint256);
    function ma_half_time() external view returns (uint256);
    function is_killed() external view returns (bool);

    function get_dy(uint256 i, uint256 j, uint256 dx) external view returns (uint256);

    function MATH() external view returns (address);
}

interface CurveCryptoMath {
    function newton_y(uint256 ANN, uint256 gamma, uint256[2] calldata x, uint256 D, uint256 i) external view returns (uint256);
}