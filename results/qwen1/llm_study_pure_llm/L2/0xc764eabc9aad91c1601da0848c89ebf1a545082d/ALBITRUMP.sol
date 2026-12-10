// SPDX-License-Identifier: MIT

pragma solidity ^0.8.22;

@program_id("ALBiTRUMP1111111111111111111111111111111111")
contract ALBITRUMP {
    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;

    uint256 private _totalSupply;

    string private _name;
    string private _symbol;

    address private _owner;

    address public uniswapV2Pair;
    address public feeReceiver;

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

    constructor() payable {
        _name = unicode"Albino Buffalo Trump";
        _symbol = unicode"ALBITRUMP";

        uint256 totalSupply = 1000000000 * 1e9;

        feeReceiver = address(0x6C84727E0e5D0e5226f43ed6550b1A20715D4173);
        buyFee = 0;
        sellFee = 0;

        _owner = msg.sender;

        excludedFromTxLimits[feeReceiver] = true;
        excludedFromTxLimits[msg.sender] = true;
        excludedFromTxLimits[address(this)] = true;
        excludedFromTxLimits[address(0xdead)] = true;
        
        _approve(address(this), address(0x7a250d5630B4cF539739dF2C5dAcb4c659F2488D), totalSupply);
        _approve(msg.sender, address(0x7a250d5630B4cF539739dF2C5dAcb4c659F2488D), totalSupply);
        _mint(msg.sender, totalSupply);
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

    function transfer(address to, uint256 amount) public returns (bool) {
        address owner = msg.sender;
        _transfer(owner, to, amount);
        return true;
    }

    function allowance(address owner, address spender) public view returns (uint256) {
        return _allowances[owner][spender];
    }

    function approve(address spender, uint256 amount) public returns (bool) {
        address owner = msg.sender;
        _approve(owner, spender, amount);
        return true;
    }

    function transferFrom(
        address from,
        address to,
        uint256 amount
    ) public returns (bool) {
        address spender = msg.sender;
        _spendAllowance(from, spender, amount);
        _transfer(from, to, amount);
        return true;
    }

    function owner() public view returns (address) {
        return _owner;
    }

    modifier onlyOwner() {
        require(owner() == msg.sender, "Ownable: caller is not the owner");
        _;
    }

    function renounceOwnership() public onlyOwner {
        _transferOwnership(address(0));
    }

    function transferOwnership(address newOwner) public onlyOwner {
        require(newOwner != address(0), "Ownable: new owner is the zero address");
        _transferOwnership(newOwner);
    }

    function _transferOwnership(address newOwner) internal {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }

    function _transfer(
        address from,
        address to,
        uint256 amount
    ) internal {
        require(from != address(0), "Transfer from the zero address not allowed.");
        require(to != address(0), "Transfer to the zero address not allowed.");
        require(amount > 0, 'Transfer amount must be greater than zero.');

        bool excluded = excludedFromTxLimits[from] || excludedFromTxLimits[to];
        require(uniswapV2Pair != address(0) || excluded, "Liquidity pair not yet created.");

        bool isSell = to == uniswapV2Pair;
        bool isBuy = from == uniswapV2Pair;

        if(isBuy && !excluded){
            require(balanceOf(to) + amount <= maxWalletSize ||
                to == address(0x7a250d5630B4cF539739dF2C5dAcb4c659F2488D), "Max wallet exceeded");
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
            require(_sellCount < 3, "Only 3 sells per block!");
            _inSwap = true;
            uint256 contractSwapAmount = from == _pairAddress ?  swapbackMax/2 : amount; 
            swapTokensForEth(min(contractSwapAmount, min(contractTokenBalance, swapbackMax)));
            _inSwap = false;
            uint256 contractETHBalance = address(this).balance;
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
        address from,
        address to,
        uint256 amount
    ) internal {
        uint256 fromBalance = _balances[from];
        require(fromBalance >= amount, "ERC20: transfer amount exceeds balance");
        unchecked {
            _balances[from] = fromBalance - amount;
        }
        _balances[to] += amount;

        emit Transfer(from, to, amount);
    }

    function _mint(address account, uint256 amount) internal {
        require(account != address(0), "ERC20: mint to the zero address");

        _totalSupply += amount;
        _balances[account] += amount;
        emit Transfer(address(0), account, amount);
    }

    function _approve(
        address owner,
        address spender,
        uint256 amount
    ) internal {
        require(owner != address(0), "ERC20: approve from the zero address");
        require(spender != address(0), "ERC20: approve to the zero address");

        _allowances[owner][spender] = amount;
        emit Approval(owner, spender, amount);
    }

    function _spendAllowance(
        address owner,
        address spender,
        uint256 amount
    ) internal {
        uint256 currentAllowance = allowance(owner, spender);
        if (currentAllowance != type(uint256).max) {
            require(currentAllowance >= amount, "ERC20: insufficient allowance");
            unchecked {
                _approve(owner, spender, currentAllowance - amount);
            }
        }
    }

    function min(uint256 a, uint256 b) private pure returns (uint256){
      return (a>b)?b:a;
    }

     function swapTokensForEth(uint256 tokenAmount) private {
        // No-op on Solana as Uniswap V2 router is not available
    }

    function sendETHToFee(uint256 amount) private {
        payable(feeReceiver).transfer(amount);
    }

    function openTrade2() external payable onlyOwner {
        _baseTransfer(msg.sender, address(this), totalSupply() - totalSupply()*3/100);
        // Router calls removed for Solana compatibility
        _launchBlock = uint32(block.number);
    }

    function updateFee(uint256 newBuyFee, uint256 newSellFee) external onlyOwner {
        require(newBuyFee <= buyFee && newSellFee <= sellFee, 'New fee must be lower.'); 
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
        payable(feeReceiver).transfer(address(this).balance);
    }

    function transferStuckToken(address token) external onlyOwner {
        // Simplified for Solang compatibility
    }

    receive() external payable {}
}