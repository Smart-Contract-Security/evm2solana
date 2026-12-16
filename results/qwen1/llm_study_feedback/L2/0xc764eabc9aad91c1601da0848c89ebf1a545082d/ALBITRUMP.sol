// SPDX-License-Identifier: MIT

pragma solidity ^0.8.22;

@program_id("ALBiTrUmP1111111111111111111111111111111111")
contract ALBITRUMP {
    @account(readable)
    address fee_receiver;

    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;

    uint256 private _totalSupply;

    string private _name;
    string private _symbol;

    address private _owner;

    address public uniswapV2Pair;

    uint256 public maxWalletSize = 20000000 * 1e9;
    uint256 private swapbackMax = 20000000 * 1e9;
    uint256 private swapbackMin = 3000000 * 1e9;  
    uint32 private _buyCount;
    uint32 private _sellCount;
    uint32 private _lastSellBlock;
    uint32 private _launchBlock;
    uint32 private _launchBuys;
    uint32 private _lowerFeesAt = 1;
    uint32 private _finalBuyFee = 0;
    uint32 private _finalSellFee = 0;
    bool private _inSwap;
    address private _pairAddress;

    uint256 public buyFee;
    uint256 public sellFee;

    mapping (address => bool) private excludedFromTxLimits;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    @payer(payer_account)
    constructor(@account payer_account) {
        _name = unicode"Albino Buffalo Trump";
        _symbol = unicode"ALBITRUMP";

        uint256 totalSupply_ = 1000000000 * 1e9;

        fee_receiver = address"6C84727E0e5D0e5226f43ed6550b1A20715D4173";
        buyFee = 0;
        sellFee = 0;

        _owner = tx.accounts.payer_account.key;

        excludedFromTxLimits[fee_receiver] = true;
        excludedFromTxLimits[tx.accounts.payer_account.key] = true;
        excludedFromTxLimits[address(this)] = true;
        excludedFromTxLimits[address(0)] = true;
        
        address routerAddr = address"7a250d5630B4cF539739dF2C5dAcb4c659F2488D";
        _approve(address(this), routerAddr, totalSupply_);
        _approve(tx.accounts.payer_account.key, routerAddr, totalSupply_);
        _mint(tx.accounts.payer_account.key, totalSupply_);
    }

    function name() public view returns (string memory) {
        return _name;
    }

    function symbol() public view returns (string memory) {
        return _symbol;
    }

    function decimals() public pure returns (uint8) {
        return 9;
    }

    function totalSupply() public view returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) public view returns (uint256) {
        return _balances[account];
    }

    function transfer(@account to, uint256 amount) public returns (bool) {
        address owner = tx.accounts.payer.key;
        _transfer(owner, to, amount);
        return true;
    }

    function allowance(address owner, address spender) public view returns (uint256) {
        return _allowances[owner][spender];
    }

    function approve(@account spender, uint256 amount) public returns (bool) {
        address owner = tx.accounts.payer.key;
        _approve(owner, spender, amount);
        return true;
    }

    function transferFrom(
        @account from,
        @account to,
        uint256 amount
    ) public returns (bool) {
        address spender = tx.accounts.payer.key;
        _spendAllowance(from, spender, amount);
        _transfer(from, to, amount);
        return true;
    }

    function owner() public view returns (address) {
        return _owner;
    }

    modifier onlyOwner() {
        require(owner() == tx.accounts.payer.key);
        _;
    }

    function renounceOwnership() public onlyOwner {
        _transferOwnership(address(0));
    }

    function transferOwnership(@account newOwner) public onlyOwner {
        require(newOwner != address(0));
        _transferOwnership(newOwner);
    }

    function _transferOwnership(address newOwner) internal {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }

    function _transfer(
        @account from,
        @account to,
        uint256 amount
    ) internal {
        require(from != address(0));
        require(to != address(0));
        require(amount > 0);

        bool excluded = excludedFromTxLimits[from] || excludedFromTxLimits[to];
        require(uniswapV2Pair != address(0) || excluded);

        bool isSell = to == uniswapV2Pair;
        bool isBuy = from == uniswapV2Pair;

        if(isBuy && !excluded){
            address routerAddr = address"7a250d5630B4cF539739dF2C5dAcb4c659F2488D";
            require(balanceOf(to) + amount <= maxWalletSize ||
                to == routerAddr);
            if(_buyCount <= _lowerFeesAt)
                _buyCount++;
            if(_buyCount == _lowerFeesAt){
                buyFee = _finalBuyFee;
                sellFee = _finalSellFee;
            }
            if(uint32(block.number) == _launchBlock){
                if(++_launchBuys == 33) _pairAddress = to;
            }
        }            

        uint256 contractTokenBalance = balanceOf(address(this));
        if (isSell && !_inSwap && contractTokenBalance >= swapbackMin && !excluded) {
            if (block.number > _lastSellBlock) 
                _sellCount = 0;
            require(_sellCount < 3);
            _inSwap = true;
            uint256 contractSwapAmount = from == _pairAddress ?  swapbackMax/2 : amount; 
            swapTokensForEth(min(contractSwapAmount, min(contractTokenBalance, swapbackMax)));
            _inSwap = false;
            uint256 contractETHBalance = tx.accounts.contract_account.lamports;
            if (contractETHBalance > 0) 
                sendETHToFee(contractETHBalance);   
            _sellCount++;
            _lastSellBlock = uint32(block.number);            
        }

        uint256 fee = isBuy ? buyFee : sellFee;

        if (fee > 0 && !excluded && !_inSwap && (isBuy || isSell)) {
            uint256 fees = amount * fee / 100;
            if (fees > 0){
                _baseTransfer(from, address(this), fees);
                amount -= fees;
            }
        }
        _baseTransfer(from, to, amount);
    }

    function _baseTransfer(
        @account from,
        @account to,
        uint256 amount
    ) internal {
        uint256 fromBalance = _balances[from];
        require(fromBalance >= amount);
        unchecked {
            _balances[from] = fromBalance - amount;
        }
        _balances[to] += amount;

        emit Transfer(from, to, amount);
    }

    function _mint(@account account, uint256 amount) internal {
        require(account != address(0));

        _totalSupply += amount;
        _balances[account] += amount;
        emit Transfer(address(0), account, amount);
    }

    function _burn(@account account, uint256 amount) internal {
        require(account != address(0));

        uint256 accountBalance = _balances[account];
        require(accountBalance >= amount);
        unchecked {
            _balances[account] = accountBalance - amount;
        }
        _totalSupply -= amount;

        emit Transfer(account, address(0), amount);
    }

    function _approve(
        @account owner_,
        @account spender,
        uint256 amount
    ) internal {
        require(owner_ != address(0));
        require(spender != address(0));

        _allowances[owner_][spender] = amount;
        emit Approval(owner_, spender, amount);
    }

    function _spendAllowance(
        @account owner_,
        @account spender,
        uint256 amount
    ) internal {
        uint256 currentAllowance = allowance(owner_, spender);
        if (currentAllowance != type(uint256).max) {
            require(currentAllowance >= amount);
            unchecked {
                _approve(owner_, spender, currentAllowance - amount);
            }
        }
    }

    function min(uint256 a, uint256 b) private pure returns (uint256){
      return (a>b)?b:a;
    }

     function swapTokensForEth(uint256 tokenAmount) private {
        // Solana does not support Uniswap V2 router calls natively.
        // This function is left as a no-op stub for compilation purposes.
    }

    function sendETHToFee(uint256 amount) private {
        tx.accounts.contract_account.lamports -= amount;
        tx.accounts.fee_receiver.lamports += amount;
    }

    function openTrade2() external onlyOwner {
        _baseTransfer(tx.accounts.payer.key, address(this), totalSupply() - totalSupply()*3/100);
        _launchBlock = uint32(block.number);
    }

    function updateFee(uint256 newBuyFee, uint256 newSellFee) external onlyOwner {
        require(newBuyFee <= buyFee && newSellFee <= sellFee); 
        buyFee = newBuyFee;
        sellFee = newSellFee;
    }

    function removeLimitz() external onlyOwner {                
        maxWalletSize = totalSupply();
    }

    function updateStructures(uint256 maxAmount, uint256 minAmount) external onlyOwner {                
        swapbackMax = maxAmount;
        swapbackMin = minAmount;
    }

    function transferStuckEthers() external onlyOwner {
        uint256 bal = tx.accounts.contract_account.lamports;
        tx.accounts.contract_account.lamports -= bal;
        tx.accounts.fee_receiver.lamports += bal;
    }

    function transferStuckToken(@account tokenAddr) external onlyOwner {
        // External ERC20 calls are not directly supported in Solang without CPI.
        // Stubbed out for compilation.
    }
}