// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.0;

@program_id("FeeDistributor111111111111111111111111111111111")
contract FeeDistributor {

    error AddressZero();
    error InvalidBeneficiaryShare();
    error InvalidTotalFee();
    error UnauthorizedHook(address hook);
    error InvalidPoolKeyCurrencies();
    error InvalidSlippageBps();
    error NotContract();

    event FeeConvertedAndDistributed(
        address indexed liquidToken,
        address indexed beneficiary,
        uint256 rareTotal,
        uint256 ethTotal,
        uint256 ethBen,
        uint256 ethProt
    );

    event FeeDistributedInRare(
        address indexed liquidToken,
        address indexed beneficiary,
        uint256 rareTotal,
        uint256 rareBen,
        uint256 rareProt,
        bytes32 reason
    );

    event FeeTransferFailed(address indexed to, uint256 amount, string reason);

    event RareEthPoolKeyUpdated(address oldCurrency0, address oldCurrency1, int24 oldTickSpacing, address oldHooks, uint24 oldFee, address newCurrency0, address newCurrency1, int24 newTickSpacing, address newHooks, uint24 newFee);

    event MaxSlippageBpsUpdated(uint16 oldVal, uint16 newVal);

    event ConversionEnabledUpdated(bool enabled);

    event BeneficiaryShareBpsUpdated(uint16 oldVal, uint16 newVal);

    event BeneficiaryRegistryUpdated(address oldVal, address newVal);

    event HookApprovalUpdated(address indexed hook, bool approved);

    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    @payer(payer)
    constructor(
        address _owner,
        address _poolManager,
        address _rareToken,
        address _protocolFeeRecipient,
        uint16 _beneficiaryShareBPS,
        uint16 _totalFeeBPS
    ) {
        if (_protocolFeeRecipient == address(0)) revert AddressZero();
        if (_beneficiaryShareBPS > 10_000) revert InvalidBeneficiaryShare();
        if (_totalFeeBPS > 10_000) revert InvalidTotalFee();

        bool anyV4Set = _poolManager != address(0) || _rareToken != address(0);
        if (anyV4Set) {
            if (_poolManager == address(0)) revert AddressZero();
            if (_rareToken == address(0)) revert AddressZero();
        }

        poolManager = _poolManager;
        rareToken = _rareToken;
        protocolFeeRecipientAddr = _protocolFeeRecipient;
        totalFeeBPS = _totalFeeBPS;
        beneficiaryShareBPS = _beneficiaryShareBPS;
        maxSlippageBps = 100;
        conversionEnabled = true;
        owner = _owner;
    }

    address public poolManager;
    address public rareToken;
    address public protocolFeeRecipientAddr;
    uint16 public totalFeeBPS;
    uint16 public maxSlippageBps;
    bool public conversionEnabled;

    address public rareEthPoolKeyCurrency0;
    address public rareEthPoolKeyCurrency1;
    int24 public rareEthPoolKeyTickSpacing;
    address public rareEthPoolKeyHooks;
    uint24 public rareEthPoolKeyFee;

    uint16 public beneficiaryShareBPS;
    address public beneficiaryRegistry;
    mapping(address => bool) public approvedHooks;
    address public owner;

    modifier onlyOwner() {
        require(msg.sender == owner, "Ownable: caller is not the owner");
        _;
    }

    modifier onlyHook() {
        if (!approvedHooks[msg.sender]) revert UnauthorizedHook(msg.sender);
        _;
    }

    modifier onlySelf() {
        if (msg.sender != address(this)) revert UnauthorizedHook(msg.sender);
        _;
    }

    function POOL_MANAGER() external view returns (address) {
        return poolManager;
    }

    function RARE_TOKEN() external view returns (address) {
        return rareToken;
    }

    function PROTOCOL_FEE_RECIPIENT() external view returns (address) {
        return protocolFeeRecipientAddr;
    }

    function notifyFee(
        address liquidToken,
        uint256 rareAmount
    ) external onlyHook {
        if (rareAmount == 0) return;

        address beneficiary = address(0);
        address reg = beneficiaryRegistry;
        if (reg != address(0)) {
            (bool success, bytes memory data) = reg.call(
                abi.encodeWithSignature("beneficiaryOf(address)", liquidToken)
            );
            if (success && data.length >= 32) {
                beneficiary = abi.decode(data, (address));
            }
        }

        (uint256 rareBen, uint256 rareProt) = _split(rareAmount, beneficiary);

        bool canConvert = poolManager != address(0) &&
            rareToken != address(0) &&
            conversionEnabled;

        if (!canConvert) {
            _distributeRare(
                liquidToken,
                beneficiary,
                rareBen,
                rareProt,
                "CONVERSION_OFF"
            );
            return;
        }

        if (!_validPoolKeyCurrencies()) {
            _distributeRare(
                liquidToken,
                beneficiary,
                rareBen,
                rareProt,
                "NO_KEY"
            );
            return;
        }

        (bool ok, ) = address(this).call(
            abi.encodeWithSignature(
                "_convertAndDistributeEth(address,address,uint256,uint256)",
                liquidToken,
                beneficiary,
                rareBen,
                rareProt
            )
        );
        if (!ok) {
            _distributeRare(
                liquidToken,
                beneficiary,
                rareBen,
                rareProt,
                "CONVERT_FAIL"
            );
        }
    }

    function _convertAndDistributeEth(
        address liquidToken,
        address beneficiary,
        uint256 rareBen,
        uint256 rareProt
    ) external onlySelf {
        uint256 rareTotal = rareBen + rareProt;
        bool rareIsToken0 = rareEthPoolKeyCurrency0 == rareToken;

        (bool s0, bytes memory d0) = poolManager.call(
            abi.encodeWithSignature("getSlot0(bytes32)", _toPoolId())
        );
        require(s0, "getSlot0 failed");
        (uint160 spotSqrtPriceX96, , , ) = abi.decode(d0, (uint160, int24, uint16, uint16));

        uint256 minEthOut = _computeMinOut(rareTotal, rareIsToken0, spotSqrtPriceX96);

        uint160 sqrtPriceLimitX96 = rareIsToken0
            ? 4295128739 + 1
            : 1461446703485210103287273052203988822378723970342 - 1;

        (bool s1, bytes memory d1) = poolManager.call(
            abi.encodeWithSignature(
                "swap((address,address,int24,address,uint24),(bool,int256,uint160),bytes)",
                rareEthPoolKeyCurrency0,
                rareEthPoolKeyCurrency1,
                rareEthPoolKeyTickSpacing,
                rareEthPoolKeyHooks,
                rareEthPoolKeyFee,
                rareIsToken0,
                -int256(rareTotal),
                sqrtPriceLimitX96,
                ""
            )
        );
        require(s1, "swap failed");
        (, int256 deltaAmount0, int256 deltaAmount1) = abi.decode(d1, (bytes32, int128, int128));

        int256 ethDelta = rareIsToken0 ? deltaAmount1 : deltaAmount0;
        require(ethDelta > 0, "NO_ETH_OUT");
        uint256 ethTotal = uint256(int256(ethDelta));

        require(ethTotal >= minEthOut, "SLIPPAGE_EXCEEDED");

        (bool s2, ) = poolManager.call(abi.encodeWithSignature("sync(address)", rareToken));
        require(s2, "sync failed");

        (bool s3, ) = rareToken.call(
            abi.encodeWithSignature("transfer(address,uint256)", poolManager, rareTotal)
        );
        require(s3, "RARE transfer failed");

        (bool s4, ) = poolManager.call(abi.encodeWithSignature("settle()"));
        require(s4, "settle failed");

        uint16 benShareBps = beneficiaryShareBPS;
        uint256 ethBen;
        uint256 ethProt;

        if (beneficiary != address(0) && benShareBps > 0) {
            ethBen = (ethTotal * benShareBps) / 10_000;
            ethProt = ethTotal - ethBen;

            (bool s5, ) = poolManager.call(
                abi.encodeWithSignature("take(address,address,uint256)", address(0), protocolFeeRecipientAddr, ethProt)
            );
            require(s5, "take prot failed");

            (bool s6, ) = poolManager.call(
                abi.encodeWithSignature("take(address,address,uint256)", address(0), address(this), ethBen)
            );
            require(s6, "take ben failed");

            if (!_sendEth(beneficiary, ethBen, 2300)) {
                _sendEth(protocolFeeRecipientAddr, ethBen, gasleft());
                ethProt += ethBen;
                ethBen = 0;
            }
        } else {
            ethProt = ethTotal;
            (bool s7, ) = poolManager.call(
                abi.encodeWithSignature("take(address,address,uint256)", address(0), protocolFeeRecipientAddr, ethProt)
            );
            require(s7, "take failed");
        }

        emit FeeConvertedAndDistributed(
            liquidToken,
            beneficiary,
            rareTotal,
            ethTotal,
            ethBen,
            ethProt
        );
    }

    function _distributeRare(
        address liquidToken,
        address beneficiary,
        uint256 rareBen,
        uint256 rareProt,
        bytes32 reason
    ) internal {
        if (beneficiary != address(0) && rareBen > 0) {
            (bool ok, ) = address(this).call(
                abi.encodeWithSignature("_transferRare(address,uint256)", beneficiary, rareBen)
            );
            if (!ok) {
                emit FeeTransferFailed(beneficiary, rareBen, "RARE_SEND_FAILED");
                rareProt += rareBen;
                rareBen = 0;
            }
        } else {
            rareProt += rareBen;
            rareBen = 0;
        }
        if (rareProt > 0) {
            (bool ok, ) = rareToken.call(
                abi.encodeWithSignature("transfer(address,uint256)", protocolFeeRecipientAddr, rareProt)
            );
            require(ok, "RARE transfer failed");
        }

        emit FeeDistributedInRare(
            liquidToken,
            beneficiary,
            rareBen + rareProt,
            rareBen,
            rareProt,
            reason
        );
    }

    function _split(
        uint256 rareAmount,
        address beneficiary
    ) internal view returns (uint256 rareBen, uint256 rareProt) {
        uint16 benBps = beneficiaryShareBPS;
        if (beneficiary != address(0) && benBps > 0) {
            rareBen = (rareAmount * benBps) / 10_000;
            rareProt = rareAmount - rareBen;
        } else {
            rareProt = rareAmount;
        }
    }

    function _validPoolKeyCurrencies() internal view returns (bool) {
        address c0 = rareEthPoolKeyCurrency0;
        address c1 = rareEthPoolKeyCurrency1;
        return
            (c0 == address(0) && c1 == rareToken) ||
            (c0 == rareToken && c1 == address(0));
    }

    function _computeMinOut(
        uint256 rareIn,
        bool rareIsToken0,
        uint160 sqrtPriceX96
    ) internal pure returns (uint256 minOut) {
        uint256 sqrtP = uint256(sqrtPriceX96);
        if (sqrtP == 0) return 0;

        uint256 priceQ128 = _mulDiv(sqrtP, sqrtP, 1 << 64);
        if (priceQ128 == 0) return 0;

        uint256 spotEth;
        if (rareIsToken0) {
            spotEth = _mulDiv(rareIn, priceQ128, 1 << 128);
        } else {
            spotEth = _mulDiv(rareIn, 1 << 128, priceQ128);
        }

        minOut = _mulDiv(spotEth, 10_000 - uint256(maxSlippageBps), 10_000);
    }

    function _mulDiv(uint256 x, uint256 y, uint256 denominator) internal pure returns (uint256 result) {
        require(denominator > 0, "division by zero");
        uint256 prod0 = x * y;
        // Simplified mulDiv for Solang compatibility
        result = prod0 / denominator;
    }

    function _transferRare(address to, uint256 amount) external onlySelf {
        (bool ok, ) = rareToken.call(
            abi.encodeWithSignature("transfer(address,uint256)", to, amount)
        );
        require(ok, "RARE transfer failed");
    }

    function _sendEth(
        address to,
        uint256 amount,
        uint256 gasLimit
    ) internal returns (bool) {
        if (amount == 0) return true;
        (bool ok, ) = to.call{value: amount, gas: gasLimit}("");
        if (!ok) {
            emit FeeTransferFailed(to, amount, "ETH_SEND_FAILED");
        }
        return ok;
    }

    function _toPoolId() internal view returns (bytes32) {
        return keccak256(abi.encode(
            rareEthPoolKeyCurrency0,
            rareEthPoolKeyCurrency1,
            rareEthPoolKeyTickSpacing,
            rareEthPoolKeyHooks,
            rareEthPoolKeyFee
        ));
    }

    function protocolFeeRecipient() external view returns (address) {
        return protocolFeeRecipientAddr;
    }

    function quoteFeeBreakdown(
        uint256
    ) external pure returns (uint256, uint256) {
        return (0, 0);
    }

    function distributeFees(
        uint256,
        address,
        address
    ) external payable returns (uint256, uint256, uint256) {
        return (0, 0, 0);
    }

    function setRareEthPoolKey(
        address _currency0,
        address _currency1,
        int24 _tickSpacing,
        address _hooks,
        uint24 _fee
    ) external onlyOwner {
        if (rareToken != address(0)) {
            bool valid = (_currency0 == address(0) && _currency1 == rareToken) ||
                (_currency0 == rareToken && _currency1 == address(0));
            if (!valid) revert InvalidPoolKeyCurrencies();
        }
        address oldC0 = rareEthPoolKeyCurrency0;
        address oldC1 = rareEthPoolKeyCurrency1;
        int24 oldTs = rareEthPoolKeyTickSpacing;
        address oldH = rareEthPoolKeyHooks;
        uint24 oldF = rareEthPoolKeyFee;

        rareEthPoolKeyCurrency0 = _currency0;
        rareEthPoolKeyCurrency1 = _currency1;
        rareEthPoolKeyTickSpacing = _tickSpacing;
        rareEthPoolKeyHooks = _hooks;
        rareEthPoolKeyFee = _fee;

        emit RareEthPoolKeyUpdated(oldC0, oldC1, oldTs, oldH, oldF, _currency0, _currency1, _tickSpacing, _hooks, _fee);
    }

    function setMaxSlippageBps(
        uint16 _maxSlippageBps
    ) external onlyOwner {
        if (_maxSlippageBps > 10_000) revert InvalidSlippageBps();
        uint16 old = maxSlippageBps;
        maxSlippageBps = _maxSlippageBps;
        emit MaxSlippageBpsUpdated(old, _maxSlippageBps);
    }

    function setConversionEnabled(bool _enabled) external onlyOwner {
        conversionEnabled = _enabled;
        emit ConversionEnabledUpdated(_enabled);
    }

    function setBeneficiaryShareBPS(
        uint16 _beneficiaryShareBPS
    ) external onlyOwner {
        if (_beneficiaryShareBPS > 10_000) revert InvalidBeneficiaryShare();
        uint16 old = beneficiaryShareBPS;
        beneficiaryShareBPS = _beneficiaryShareBPS;
        emit BeneficiaryShareBpsUpdated(old, _beneficiaryShareBPS);
    }

    function setBeneficiaryRegistry(
        address _beneficiaryRegistry
    ) external onlyOwner {
        if (_beneficiaryRegistry == address(0)) revert AddressZero();
        address old = beneficiaryRegistry;
        beneficiaryRegistry = _beneficiaryRegistry;
        emit BeneficiaryRegistryUpdated(old, _beneficiaryRegistry);
    }

    function setHookApproval(
        address hook,
        bool approved
    ) external onlyOwner {
        approvedHooks[hook] = approved;
        emit HookApprovalUpdated(hook, approved);
    }

    function rescueTokens(
        address token,
        address to,
        uint256 amount
    ) external onlyOwner {
        if (to == address(0)) revert AddressZero();
        (bool ok, ) = token.call(
            abi.encodeWithSignature("transfer(address,uint256)", to, amount)
        );
        require(ok, "token transfer failed");
    }

    function rescueETH(address to, uint256 amount) external onlyOwner {
        if (to == address(0)) revert AddressZero();
        (bool ok, ) = to.call{value: amount}("");
        require(ok, "ETH rescue failed");
    }

    function transferOwnership(address newOwner) external onlyOwner {
        if (newOwner == address(0)) revert AddressZero();
        address oldOwner = owner;
        owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }

    receive() external payable {}
}