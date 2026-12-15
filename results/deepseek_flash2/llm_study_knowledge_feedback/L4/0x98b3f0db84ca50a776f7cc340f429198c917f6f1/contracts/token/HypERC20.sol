// SPDX-License-Identifier: Apache-2.0
pragma solidity >=0.8.0;

import {Quote} from "../interfaces/ITokenBridge.sol";

/**
 * @title Hyperlane ERC20 Token Router that extends ERC20 with remote transfer functionality.
 * @author Abacus Works
 * @dev Supply on each chain is not constant but the aggregate supply across all chains is.
 */
contract HypERC20 {
    uint8 private immutable _decimals;
    string private _name;
    string private _symbol;
    mapping(address => uint256) private _balances;
    uint256 private _totalSupply;
    mapping(address => mapping(address => uint256)) private _allowances;

    // TokenRouter state
    uint256 private _scaleNumerator;
    uint256 private _scaleDenominator;
    address private _mailbox;
    address private _hook;
    address private _interchainSecurityModule;
    address private _owner;

    constructor(
        uint8 __decimals,
        uint256 _scaleNumerator_,
        uint256 _scaleDenominator_,
        address _mailbox_
    ) {
        _decimals = __decimals;
        _scaleNumerator = _scaleNumerator_;
        _scaleDenominator = _scaleDenominator_;
        _mailbox = _mailbox_;
    }

    /**
     * @notice Initializes the Hyperlane router, ERC20 metadata, and mints initial supply to deployer.
     * @param _totalSupply The initial supply of the token.
     * @param _name The name of the token.
     * @param _symbol The symbol of the token.
     */
    function initialize(
        uint256 _totalSupply,
        string memory _name_,
        string memory _symbol_,
        address _hook_,
        address _interchainSecurityModule_,
        address _owner_,
        address _deployer
    ) public {
        require(_totalSupply > 0, "Invalid total supply");
        _name = _name_;
        _symbol = _symbol_;
        _mint(_deployer, _totalSupply);
        _hook = _hook_;
        _interchainSecurityModule = _interchainSecurityModule_;
        _owner = _owner_;
    }

    function decimals() public view returns (uint8) {
        return _decimals;
    }

    function name() public view returns (string memory) {
        return _name;
    }

    function symbol() public view returns (string memory) {
        return _symbol;
    }

    function totalSupply() public view returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) public view returns (uint256) {
        return _balances[account];
    }

    function allowance(address owner, address spender) public view returns (uint256) {
        return _allowances[owner][spender];
    }

    function transfer(address to, uint256 amount, address sender) public returns (bool) {
        _transfer(sender, to, amount);
        return true;
    }

    function approve(address spender, uint256 amount, address sender) public returns (bool) {
        _allowances[sender][spender] = amount;
        return true;
    }

    function transferFrom(address from, address to, uint256 amount, address sender) public returns (bool) {
        uint256 currentAllowance = _allowances[from][sender];
        require(currentAllowance >= amount, "ERC20: transfer amount exceeds allowance");
        _allowances[from][sender] = currentAllowance - amount;
        _transfer(from, to, amount);
        return true;
    }

    function _transfer(address from, address to, uint256 amount) internal {
        require(from != address(0), "ERC20: transfer from the zero address");
        require(to != address(0), "ERC20: transfer to the zero address");
        require(_balances[from] >= amount, "ERC20: transfer amount exceeds balance");
        _balances[from] -= amount;
        _balances[to] += amount;
    }

    function _mint(address account, uint256 amount) internal {
        require(account != address(0), "ERC20: mint to the zero address");
        _totalSupply += amount;
        _balances[account] += amount;
    }

    function _burn(address account, uint256 amount) internal {
        require(account != address(0), "ERC20: burn from the zero address");
        require(_balances[account] >= amount, "ERC20: burn amount exceeds balance");
        _balances[account] -= amount;
        _totalSupply -= amount;
    }

    // ============ TokenRouter functions ============

    /**
     * @dev Returns the address of this contract as the token address.
     */
    function token() public view returns (address) {
        return address(this);
    }

    /**
     * @dev Overrides to burn `_amount` of token from `_sender` balance.
     */
    function _transferFromSender(uint256 _amount, address _sender) internal {
        _burn(_sender, _amount);
    }

    /**
     * @dev Overrides to mint `_amount` of token to `_recipient` balance.
     */
    function _transferTo(
        address _recipient,
        uint256 _amount
    ) internal {
        _mint(_recipient, _amount);
    }

    // TokenRouter public functions
    function owner() public view returns (address) {
        return _owner;
    }

    function mailbox() public view returns (address) {
        return _mailbox;
    }

    function hook() public view returns (address) {
        return _hook;
    }

    function interchainSecurityModule() public view returns (address) {
        return _interchainSecurityModule;
    }

    function scaleNumerator() public view returns (uint256) {
        return _scaleNumerator;
    }

    function scaleDenominator() public view returns (uint256) {
        return _scaleDenominator;
    }

    function quoteRemoteTransfer(
        uint32 _destinationDomain,
        address _recipient,
        uint256 _amount,
        bytes memory _hookMetadata
    ) public view returns (Quote memory) {
        // Simplified quote implementation
        Quote memory quote;
        quote.fee = 0;
        return quote;
    }

    function transferRemote(
        uint32 _destinationDomain,
        address _recipient,
        uint256 _amount,
        bytes memory _hookMetadata
    ) public payable returns (bytes32) {
        _transferFromSender(_amount, msg.sender);
        // Return a placeholder message ID
        return bytes32(0);
    }
}