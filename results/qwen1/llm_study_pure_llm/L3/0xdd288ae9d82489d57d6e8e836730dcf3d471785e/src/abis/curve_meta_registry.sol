// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.4;

interface CurveMetaRegistry {
    // Registry and handler related
    function get_registry_handlers_from_pool(address _pool) external view returns (address[10] memory);
    function get_base_registry(address registry_handler) external view returns (address);
    function get_base_pool(address pool) external view returns (address);

    // Pool registration
    function is_registered_1(address _pool) external view returns (bool);
    function is_registered_2(address _pool, uint256 _handler_id) external view returns (bool);
    
    // Pool count and list
    function pool_count() external view returns (uint256);
    function pool_list(uint256 _index) external view returns (address);
    
    // Coin information
    function get_n_coins_1(address _pool) external view returns (uint256);
    function get_n_coins_2(address _pool, uint256 _handler_id) external view returns (uint256);
    function get_coins_1(address _pool) external view returns (address[8] memory);
    function get_coins_2(address _pool, uint256 _handler_id) external view returns (address[8] memory);
    function get_decimals_1(address _pool) external view returns (uint256[8] memory);
    function get_decimals_2(address _pool, uint256 _handler_id) external view returns (uint256[8] memory);
    
    // Balance information
    function get_balances_1(address _pool) external view returns (uint256[8] memory);
    function get_balances_2(address _pool, uint256 _handler_id) external view returns (uint256[8] memory);
    function get_admin_balances_1(address _pool) external view returns (uint256[8] memory);
    function get_admin_balances_2(address _pool, uint256 _handler_id) external view returns (uint256[8] memory);
    
    // Underlying coins (for meta pools)
    function get_underlying_coins_1(address _pool) external view returns (address[8] memory);
    function get_underlying_coins_2(address _pool, uint256 _handler_id) external view returns (address[8] memory);
    function get_underlying_decimals_1(address _pool) external view returns (uint256[8] memory);
    function get_underlying_decimals_2(address _pool, uint256 _handler_id) external view returns (uint256[8] memory);
    function get_underlying_balances_1(address _pool) external view returns (uint256[8] memory);
    function get_underlying_balances_2(address _pool, uint256 _handler_id) external view returns (uint256[8] memory);
    
    // Pool metadata
    function is_meta_1(address _pool) external view returns (bool);
    function is_meta_2(address _pool, uint256 _handler_id) external view returns (bool);
    function get_pool_name_1(address _pool) external view returns (string memory);
    function get_pool_name_2(address _pool, uint256 _handler_id) external view returns (string memory);
    function get_pool_asset_type_1(address _pool) external view returns (uint256);
    function get_pool_asset_type_2(address _pool, uint256 _handler_id) external view returns (uint256);
    
    // LP token
    function get_lp_token_1(address _pool) external view returns (address);
    function get_lp_token_2(address _pool, uint256 _handler_id) external view returns (address);
    
    // Pool parameters and fees
    function get_pool_params_1(address _pool) external view returns (uint256[20] memory);
    function get_pool_params_2(address _pool, uint256 _handler_id) external view returns (uint256[20] memory);
    function get_fees_1(address _pool) external view returns (uint256[10] memory);
    function get_fees_2(address _pool, uint256 _handler_id) external view returns (uint256[10] memory);
}