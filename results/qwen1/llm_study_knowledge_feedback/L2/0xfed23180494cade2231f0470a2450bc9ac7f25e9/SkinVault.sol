// SPDX-License-Identifier: MIT

import 'solana';

abstract contract Context {
    function _msgSender() internal view virtual returns (address) {
        return tx.accounts.dataAccount.key;
    }

    function _msgData() internal view virtual returns (bytes memory) {
        return "";
    }

    function _contextSuffixLength() internal view virtual returns (uint64) {
        return 0;
    }
}

abstract contract Ownable is Context {
    address private _owner;

    event OwnershipTransferred(address previousOwner, address newOwner);

    constructor(address initialOwner) {
        require(initialOwner != address(0), "OwnableInvalidOwner");
        _transferOwnership(initialOwner);
    }

    modifier onlyOwner() {
        _checkOwner();
        _;
    }

    function owner() public view virtual returns (address) {
        return _owner;
    }

    function _checkOwner() internal view virtual {
        require(owner() == _msgSender(), "OwnableUnauthorizedAccount");
    }

    function renounceOwnership() public virtual onlyOwner {
        _transferOwnership(address(0));
    }

    function transferOwnership(address newOwner) public virtual onlyOwner {
        require(newOwner != address(0), "OwnableInvalidOwner");
        _transferOwnership(newOwner);
    }

    function _transferOwnership(address newOwner) internal virtual {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }
}

abstract contract Pausable is Context {
    event Paused(address account);
    event Unpaused(address account);

    bool private _paused;

    constructor() {
        _paused = false;
    }

    modifier whenNotPaused() {
        _requireNotPaused();
        _;
    }

    modifier whenPaused() {
        _requirePaused();
        _;
    }

    function paused() public view virtual returns (bool) {
        return _paused;
    }

    function _requireNotPaused() internal view virtual {
        require(!paused(), "Pausable: paused");
    }

    function _requirePaused() internal view virtual {
        require(paused(), "Pausable: not paused");
    }

    function _pause() internal virtual whenNotPaused {
        _paused = true;
        emit Paused(_msgSender());
    }

    function _unpause() internal virtual whenPaused {
        _paused = false;
        emit Unpaused(_msgSender());
    }
}

interface IERC20Errors {}
interface IERC721Errors {}
interface IERC1155Errors {}

interface IERC20 {
    event Transfer(address from, address to, uint64 value);
    event Approval(address owner, address spender, uint64 value);

    function totalSupply() external view returns (uint64);
    function balanceOf(address account) external view returns (uint64);
    function transfer(address to, uint64 value) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint64);
    function approve(address spender, uint64 value) external returns (bool);
    function transferFrom(address from, address to, uint64 value) external returns (bool);
}

interface IERC20Metadata is IERC20 {
    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function decimals() external view returns (uint8);
}

abstract contract ERC20 is Context, IERC20, IERC20Metadata, IERC20Errors {
    mapping(address => uint64) private _balances;
    mapping(address => mapping(address => uint64)) private _allowances;
    uint64 private _totalSupply;
    string private _name;
    string private _symbol;

    constructor(string memory name_, string memory symbol_) {
        _name = name_;
        _symbol = symbol_;
    }

    function name() public view virtual returns (string memory) {
        return _name;
    }

    function symbol() public view virtual returns (string memory) {
        return _symbol;
    }

    function decimals() public view virtual returns (uint8) {
        return 18;
    }

    function totalSupply() public view virtual returns (uint64) {
        return _totalSupply;
    }

    function balanceOf(address account) public view virtual returns (uint64) {
        return _balances[account];
    }

    function transfer(address to, uint64 value) public virtual returns (bool) {
        address owner = _msgSender();
        _transfer(owner, to, value);
        return true;
    }

    function allowance(address owner, address spender) public view virtual returns (uint64) {
        return _allowances[owner][spender];
    }

    function approve(address spender, uint64 value) public virtual returns (bool) {
        address owner = _msgSender();
        _approve(owner, spender, value);
        return true;
    }

    function transferFrom(address from, address to, uint64 value) public virtual returns (bool) {
        address spender = _msgSender();
        _spendAllowance(from, spender, value);
        _transfer(from, to, value);
        return true;
    }

    function _transfer(address from, address to, uint64 value) internal {
        require(from != address(0), "ERC20InvalidSender");
        require(to != address(0), "ERC20InvalidReceiver");
        _update(from, to, value);
    }

    function _update(address from, address to, uint64 value) internal virtual {
        if (from == address(0)) {
            _totalSupply += value;
        } else {
            uint64 fromBalance = _balances[from];
            require(fromBalance >= value, "ERC20InsufficientBalance");
            unchecked {
                _balances[from] = fromBalance - value;
            }
        }

        if (to == address(0)) {
            unchecked {
                _totalSupply -= value;
            }
        } else {
            unchecked {
                _balances[to] += value;
            }
        }

        emit Transfer(from, to, value);
    }

    function _mint(address account, uint64 value) internal {
        require(account != address(0), "ERC20InvalidReceiver");
        _update(address(0), account, value);
    }

    function _burn(address account, uint64 value) internal {
        require(account != address(0), "ERC20InvalidSender");
        _update(account, address(0), value);
    }

    function _approve(address owner, address spender, uint64 value) internal {
        _approve(owner, spender, value, true);
    }

    function _approve(address owner, address spender, uint64 value, bool emitEvent) internal virtual {
        require(owner != address(0), "ERC20InvalidApprover");
        require(spender != address(0), "ERC20InvalidSpender");
        _allowances[owner][spender] = value;
        if (emitEvent) {
            emit Approval(owner, spender, value);
        }
    }

    function _spendAllowance(address owner, address spender, uint64 value) internal virtual {
        uint64 currentAllowance = allowance(owner, spender);
        if (currentAllowance < type(uint64).max) {
            require(currentAllowance >= value, "ERC20InsufficientAllowance");
            unchecked {
                _approve(owner, spender, currentAllowance - value, false);
            }
        }
    }
}

interface ISKINDEX {
    function mint(address to, uint64 amount) external;
    function burn(address from, uint64 amount) external;
    function totalSupply() external view returns (uint64);
}

@program_id("SK1NDEXProgram1D111111111111111111111111111")
contract SKINDEX is ERC20, Ownable {
    address public manager;

    @payer(payer)
    @space(512)
    constructor(address initialOwner, address payer)
        ERC20("SkinVault ETF", "SKINDEX")
        Ownable(initialOwner)
    {}

    function setManager(address _manager) external onlyOwner {
        manager = _manager;
    }

    function mint(address to, uint64 amount) external {
        require(tx.accounts.dataAccount.key == manager || tx.accounts.dataAccount.key == owner(), "Only owner/manager can mint");
        _mint(to, amount);
    }

    function burn(address from, uint64 amount) external {
        require(tx.accounts.dataAccount.key == manager, "Only manager can burn");
        _burn(from, amount);
    }
}

abstract contract ReentrancyGuard {
    uint64 private constant _NOT_ENTERED = 1;
    uint64 private constant _ENTERED = 2;
    uint64 private _status;

    constructor() {
        _status = _NOT_ENTERED;
    }

    modifier nonReentrant() {
        _nonReentrantBefore();
        _;
        _nonReentrantAfter();
    }

    function _nonReentrantBefore() private {
        require(_status != _ENTERED, "ReentrancyGuard: reentrant call");
        _status = _ENTERED;
    }

    function _nonReentrantAfter() private {
        _status = _NOT_ENTERED;
    }

    function _reentrancyGuardEntered() internal view returns (bool) {
        return _status == _ENTERED;
    }
}

@program_id("Sk1nVau1tProgram1D1111111111111111111111111")
contract SkinVault is Ownable, Pausable, ReentrancyGuard {
    address public skindex;
    address public vaultManager;
    address public developer;
    address public ethereumWallet;

    uint64 public skinsVal;
    uint64 public btcVal;

    uint64 public devFeeBP  = 100;
    uint64 public mintFeeBP = 0;
    uint64 public burnFeeBP = 500;

    uint64 public btcPoolBP  = 1000;
    uint64 public skinPoolBP = 8500;

    event AddressUpdated(string valueType, address newAddress);
    event ValueUpdated(string valueType, uint64 newValue);
    event EthReceivedByContract(uint64 ethValue);
    event EthSentFromContract(string to, uint64 ethValue);
    event BoughtOffChainAsset(string valueType, uint64 newValue);
    event SoldOffChainAsset(string valueType, uint64 newValue);
    event PoolAllocation(int64 ethDelta, int64 btcDelta, int64 skinsDelta, uint64 navAfter);
    event Minted(address user, uint64 ethIn, uint64 tokensToUser);
    event Burned(address user, uint64 tokensBurned, uint64 ethOut);
    event RefillContractEth();

    modifier onlyManager() {
        require(tx.accounts.dataAccount.key == owner() || tx.accounts.dataAccount.key == vaultManager, "Not authorized");
        _;
    }

    function pause() external onlyManager { _pause(); }
    function unpause() external onlyManager { _unpause(); }

    @payer(payer)
    @space(1024)
    constructor(address _initialOwner, address _skindex, address _EthWallet, address payer) Ownable(_initialOwner) {
        require(_initialOwner != address(0), "Dev address zero");
        skindex = _skindex;
        developer = _initialOwner;
        ethereumWallet = _EthWallet;
    }

    function setVaultManager(address manager) external onlyManager {
        vaultManager = manager;
        emit AddressUpdated("Vault Manager", vaultManager);
    }

    function setDeveloper(address devWallet) external onlyManager {
        require(devWallet != address(0), "Dev wallet zero");
        developer = devWallet;
        emit AddressUpdated("Dev Wallet", devWallet);
    }
    
    function setEthWallet(address ethWallet) external onlyManager {
        ethereumWallet = ethWallet;
        emit AddressUpdated("Eth Wallet", ethWallet);
    }
    
    function setValSkins(uint64 skinsValue) external onlyManager whenNotPaused {
        skinsVal = skinsValue;
        emit ValueUpdated("SKINS", skinsVal);
    }

    function setValBtc(uint64 btcValue) external onlyManager whenNotPaused {
        btcVal = btcValue;
        emit ValueUpdated("BTC", btcVal);
    }
    
    function setDevFeeBP(uint64 newDevFeeBP) external onlyManager whenNotPaused {
        require(newDevFeeBP <= 500, "Dev fee too high");
        devFeeBP = newDevFeeBP;
        emit ValueUpdated("Dev Fee", devFeeBP);
    }

    function setMintFeeBP(uint64 newMintFeeBP) external onlyManager whenNotPaused {
        require(newMintFeeBP <= 500, "Mint fee too high");
        mintFeeBP = newMintFeeBP;
        emit ValueUpdated("Mint Fee", mintFeeBP);
    }

    function setBurnFeeBP(uint64 newBurnFeeBP) external onlyManager whenNotPaused {
        require(newBurnFeeBP <= 1000, "Burn fee too high");
        burnFeeBP = newBurnFeeBP;
        emit ValueUpdated("Burn Fee", burnFeeBP);
    }

    function setSkinPoolBP(uint64 newSkinBP) external onlyManager whenNotPaused {
        require(newSkinBP + btcPoolBP <= 10000, "Total allocation exceeds 100%");
        skinPoolBP = newSkinBP;
        emit ValueUpdated("Skin Pool Allocation", skinPoolBP);
    }

    function setBtcPoolBP(uint64 newBtcBP) external onlyManager whenNotPaused {
        require(newBtcBP + skinPoolBP <= 10000, "Total allocation exceeds 100%");
        btcPoolBP = newBtcBP;
        emit ValueUpdated("BTC Pool Allocation", btcPoolBP);
    }

    function setPools(uint64 newSkinBP, uint64 newBtcBP) external onlyManager whenNotPaused {
        require(newSkinBP + newBtcBP <= 10000, "Total allocation exceeds 100%");
        skinPoolBP = newSkinBP;
        btcPoolBP = newBtcBP;

        emit ValueUpdated("BTC Pool Allocation", btcPoolBP);
        emit ValueUpdated("Skin Pool Allocation", skinPoolBP);
    }

    function getSkinTargetValue() public view returns (uint64) {
        return skinPoolBP * NAV();
    }

    function getSkinPoolBP() public view returns (uint64) {
        return skinPoolBP;
    }

    function getBtcTargetValue() public view returns (uint64) {
        return btcPoolBP * NAV();
    }

    function getBtcPoolBP() public view returns (uint64) {
        return btcPoolBP;
    }

    function getEthTargetValue() public view returns (uint64) {
        return (10000 - skinPoolBP - btcPoolBP) * NAV();
    }

    function getEthPoolBP() public view returns (uint64) {
        return 10000 - skinPoolBP - btcPoolBP;
    }

    function manualBalancePools() external onlyManager 
    returns (int64, int64, int64, uint64) {
        (int64 deltaEth, int64 deltaBtc, int64 deltaSkins, uint64 futureNAV) = _calculatePoolDeltas(true, 0);
        emit PoolAllocation(deltaEth, deltaBtc, deltaSkins, futureNAV);
        return (deltaEth, deltaBtc, deltaSkins, futureNAV);
    }

    function autoBalancePools(bool isMint, uint64 amountEth) internal
    returns (int64, int64, int64, uint64) {
        (int64 deltaEth, int64 deltaBtc, int64 deltaSkins, uint64 futureNAV) = _calculatePoolDeltas(isMint, amountEth);
        emit PoolAllocation(deltaEth, deltaBtc, deltaSkins, futureNAV);
        return (deltaEth, deltaBtc, deltaSkins, futureNAV);
    }

    function _mulDiv(uint64 x, uint64 y, uint64 z) internal pure returns (uint64) {
        require(z != 0, "Div by zero");
        return (x * y) / z;
    }

    function _calculatePoolDeltas(bool isMint, uint64 amountEth) internal view 
    returns (int64 deltaEth, int64 deltaBtc, int64 deltaSkins, uint64 futureNAV) {
        uint64 currNAV = NAV();
        futureNAV = isMint ? (currNAV + amountEth) : (currNAV > amountEth ? currNAV - amountEth : 0);

        uint64 targetSkins = _mulDiv(futureNAV, skinPoolBP, 10000);
        uint64 targetBtc   = _mulDiv(futureNAV, btcPoolBP , 10000);
        uint64 targetEth   =  futureNAV - targetSkins - targetBtc;

        deltaEth   = int64(targetEth)   - int64(ETH());
        deltaBtc   = int64(targetBtc)   - int64(btcVal);
        deltaSkins = int64(targetSkins) - int64(skinsVal);
    }

    function mint(uint64 amount) public whenNotPaused nonReentrant {
        require(amount > 0, "No ETH sent");
        require(NAV() > 0, "No Value could be established");

        uint64 rawMint = _mulDiv(amount, SUPPLY(), NAV());

        uint64 dFee = _mulDiv(rawMint, devFeeBP , 10000);
        uint64 mFee = _mulDiv(rawMint, mintFeeBP, 10000);

        uint64 toUser = rawMint - dFee - mFee;

        ISKINDEX(skindex).mint(tx.accounts.dataAccount.key, toUser);
        if (dFee > 0) ISKINDEX(skindex).mint(developer, dFee);

        emit Minted(tx.accounts.dataAccount.key, amount, toUser);
        autoBalancePools(true, amount);
    }

    function mintTo(address recipient, uint64 ethValue) external onlyManager whenNotPaused nonReentrant {
        require(ethValue > 0, "No value");
        require(NAV() > 0, "No Value could be established");

        uint64 rawMint = _mulDiv(ethValue, SUPPLY(), NAV());

        uint64 dFee = _mulDiv(rawMint, devFeeBP , 10000);
        uint64 mFee = _mulDiv(rawMint, mintFeeBP, 10000);

        uint64 toUser = rawMint - dFee - mFee;

        ISKINDEX(skindex).mint(recipient, toUser);
        if (dFee > 0) ISKINDEX(skindex).mint(developer, dFee);

        emit Minted(recipient, ethValue, toUser);
        autoBalancePools(true, ethValue);
    }

    function burn(uint64 amount) external whenNotPaused nonReentrant {
        require(amount > 0, "Amount zero");

        uint64 ethValue = _mulDiv(amount, NAV(), SUPPLY());
        uint64 fee      = _mulDiv(ethValue, burnFeeBP, 10000);
        uint64 payout   = ethValue - fee;

        uint64 contractEth = tx.accounts.dataAccount.lamports;

        if (contractEth < payout) {
            emit RefillContractEth();
            revert("Not enough ETH in contract for burn payout");
        }

        ISKINDEX(skindex).burn(tx.accounts.dataAccount.key, amount);

        emit Burned(tx.accounts.dataAccount.key, amount, payout);
        autoBalancePools(false, payout);
    }

    function SUPPLY() internal view returns (uint64) {
        return ISKINDEX(skindex).totalSupply();
    }

    function ETH() internal view returns (uint64) {
        return tx.accounts.dataAccount.lamports;
    }

    function NAV() internal view returns (uint64) {
        return skinsVal + btcVal + ETH();
    }

    function getBalETH() external view returns (uint64) {
        return ETH();
    }

    function getNAV() external view returns (uint64) {
        return NAV();
    }

    function getNavPerToken() external view returns (uint64) {
        uint64 supply = SUPPLY();
        return supply == 0 ? 0 : _mulDiv(NAV(), 1000000000000000000, supply);
    }

    function recieveEth(uint64 amount) external onlyManager whenNotPaused nonReentrant {
        require(amount > 0, "No ETH sent");
        emit EthReceivedByContract(amount);
    }

    function sendEthToWallet(uint64 ETHValue) external onlyManager nonReentrant {
        require(ETHValue <= tx.accounts.dataAccount.lamports, "Insufficient ETH");
        emit EthSentFromContract("Wallet", ETHValue);
    }

    function EthToBtc(uint64 ETHValue) external onlyManager whenNotPaused {
        require(ETHValue > 0, "No ETH sent");
        btcVal += ETHValue;
        emit BoughtOffChainAsset("BTC", ETHValue);
    }

    function BtcToEth(uint64 ETHValue) external onlyManager whenNotPaused {
        require(ETHValue > 0, "No ETH sent");
        btcVal -= ETHValue;
        emit SoldOffChainAsset("BTC", ETHValue);
    }

    function EthToSkins(uint64 ETHValue) external onlyManager whenNotPaused {
        require(ETHValue > 0, "No ETH sent");
        skinsVal += ETHValue;
        emit BoughtOffChainAsset("Skins", ETHValue);
    }

    function SkinsToEth(uint64 ETHValue) external onlyManager whenNotPaused {
        require(ETHValue > 0, "No ETH sent");
        skinsVal -= ETHValue;
        emit SoldOffChainAsset("Skins", ETHValue);
    }
}