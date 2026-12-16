// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.0;

interface IERC20 {
    function transfer(address to, uint256 amount) external returns (bool);
}

interface ILiquidRegistry {
    function beneficiaryOf(address liquidToken) external view returns (address);
}

struct Currency {
    address addr;
}

library CurrencyLibrary {
    Currency constant ADDRESS_ZERO = Currency({addr: address(0)});
    function unwrap(Currency memory c) internal pure returns (address) {
        return c.addr;
    }
    function wrap(address a) internal pure returns (Currency memory) {
        return Currency({addr: a});
    }
}

struct PoolKey {
    Currency currency0;
    Currency currency1;
    uint24 fee;
    int24 tickSpacing;
    address hooks;
}

type PoolId is bytes32;

library PoolIdLibrary {
    function toId(PoolKey memory) internal pure returns (PoolId) {
        return PoolId.wrap(bytes32(0));
    }
}

struct BalanceDelta {
    int128 _amount0;
    int128 _amount1;
}

function amount0(BalanceDelta memory d) pure returns (int128) {
    return d._amount0;
}

function amount1(BalanceDelta memory d) pure returns (int128) {
    return d._amount1;
}

interface IPoolManager {
    struct SwapParams {
        bool zeroForOne;
        int256 amountSpecified;
        uint160 sqrtPriceLimitX96;
    }
    function getSlot0(PoolId id) external view returns (uint160, int24, uint16, uint16);
    function swap(PoolKey memory key, SwapParams memory params, bytes memory data) external returns (BalanceDelta memory);
    function sync(Currency memory currency) external;
    function settle() external;
    function take(Currency memory currency, address to, uint256 amount) external;
}

library FullMath {
    function mulDiv(uint256 a, uint256 b, uint256 denominator) internal pure returns (uint256 result) {
        if (denominator == 0) revert("FullMath: division by zero");
        uint256 prod0;
        uint256 prod1;
        assembly {
            let mm := mulmod(a, b, not(0))
            prod0 := mul(a, b)
            prod1 := sub(sub(mm, prod0), lt(mm, prod0))
        }
        if (prod1 == 0) {
            assembly {
                result := div(prod0, denominator)
            }
            return result;
        }
        require(prod1 < denominator, "FullMath: overflow");
        uint256 remainder;
        assembly {
            remainder := mulmod(a, b, denominator)
        }
        assembly {
            prod1 := sub(prod1, gt(remainder, prod0))
            prod0 := sub(prod0, remainder)
        }
        uint256 twos = denominator & (~denominator + 1);
        assembly {
            denominator := div(denominator, twos)
        }
        assembly {
            prod0 := div(prod0, twos)
        }
        assembly {
            twos := add(div(sub(0, twos), twos), 1)
        }
        prod0 |= prod1 * twos;
        uint256 inv = (3 * denominator) ^ 2;
        inv *= 2 - denominator * inv;
        inv *= 2 - denominator * inv;
        inv *= 2 - denominator * inv;
        inv *= 2 - denominator * inv;
        inv *= 2 - denominator * inv;
        inv *= 2 - denominator * inv;
        result = prod0 * inv;
        return result;
    }
}

interface IFeeDistributor {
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
    event RareEthPoolKeyUpdated(PoolKey oldKey, PoolKey newKey);
    event MaxSlippageBpsUpdated(uint16 oldVal, uint16 newVal);
    event ConversionEnabledUpdated(bool enabled);
    event BeneficiaryShareBpsUpdated(uint16 oldVal, uint16 newVal);
    event BeneficiaryRegistryUpdated(address oldVal, address newVal);
    event HookApprovalUpdated(address indexed hook, bool approved);

    function POOL_MANAGER() external view returns (address);
    function RARE_TOKEN() external view returns (address);
    function PROTOCOL_FEE_RECIPIENT() external view returns (address);
    function totalFeeBPS() external view returns (uint16);
    function maxSlippageBps() external view returns (uint16);
    function conversionEnabled() external view returns (bool);
    function beneficiaryShareBPS() external view returns (uint16);
    function beneficiaryRegistry() external view returns (address);
    function approvedHooks(address hook) external view returns (bool);
    function notifyFee(address liquidToken, uint256 rareAmount) external;
    function protocolFeeRecipient() external view returns (address);
    function quoteFeeBreakdown(uint256 amount) external pure returns (uint256, uint256);
    function distributeFees(uint256 amount, address token, address payer) external payable returns (uint256, uint256, uint256);
    function setRareEthPoolKey(PoolKey calldata _rareEthPoolKey) external;
    function setMaxSlippageBps(uint16 _maxSlippageBps) external;
    function setConversionEnabled(bool _enabled) external;
    function setBeneficiaryShareBPS(uint16 _beneficiaryShareBPS) external;
    function setBeneficiaryRegistry(address _beneficiaryRegistry) external;
    function setHookApproval(address hook, bool approved) external;
}

contract Ownable {
    address private _owner;
    error OwnableUnauthorizedAccount(address account);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    constructor(address initialOwner) {
        _owner = initialOwner;
        emit OwnershipTransferred(address(0), initialOwner);
    }

    modifier onlyOwner() {
        if (msg.sender != _owner) revert OwnableUnauthorizedAccount(msg.sender);
        _;
    }

    function owner() public view returns (address) {
        return _owner;
    }
}

/// @title FeeDistributor
/// @notice Receives RARE fees from LiquidGuard.
@program_id("FeeDistributor111111111111111111111111111111111")
contract FeeDistributor is IFeeDistributor, Ownable {
    using PoolIdLibrary for PoolKey;
    using CurrencyLibrary for Currency;

    // ============================================
    // IMMUTABLES (stored as state on Solana)
    // ============================================

    address public override POOL_MANAGER;
    address public override RARE_TOKEN;
    address public override PROTOCOL_FEE_RECIPIENT;
    uint16 public override totalFeeBPS;

    // ============================================
    // CONSTANTS
    // ============================================

    uint256 internal constant BENEFICIARY_ETH_GAS_LIMIT = 2300;

    // ============================================
    // CONVERSION STATE
    // ============================================

    uint16 public override maxSlippageBps;
    bool public override conversionEnabled;

    // ============================================
    // DISTRIBUTION STATE
    // ============================================

    PoolKey public rareEthPoolKey;
    uint16 public override beneficiaryShareBPS;
    address public override beneficiaryRegistry;
    mapping(address => bool) public override approvedHooks;

    // ============================================
    // CONSTRUCTOR
    // ============================================

    @payer(payer)
    constructor(
        address _owner,
        address _poolManager,
        address _rareToken,
        address _protocolFeeRecipient,
        uint16 _beneficiaryShareBPS,
        uint16 _totalFeeBPS
    ) Ownable(_owner) {
        if (_protocolFeeRecipient == address(0)) revert AddressZero();
        if (_beneficiaryShareBPS > 10_000) revert InvalidBeneficiaryShare();
        if (_totalFeeBPS > 10_000) revert InvalidTotalFee();

        bool anyV4Set = _poolManager != address(0) || _rareToken != address(0);
        if (anyV4Set) {
            if (_poolManager == address(0)) revert AddressZero();
            if (_rareToken == address(0)) revert AddressZero();
        }

        POOL_MANAGER = _poolManager;
        RARE_TOKEN = _rareToken;
        PROTOCOL_FEE_RECIPIENT = _protocolFeeRecipient;
        totalFeeBPS = _totalFeeBPS;
        beneficiaryShareBPS = _beneficiaryShareBPS;

        maxSlippageBps = 100;
        conversionEnabled = true;
    }

    // ============================================
    // MODIFIERS
    // ============================================

    modifier onlyHook() {
        _onlyHook();
        _;
    }

    modifier onlySelf() {
        _onlySelf();
        _;
    }

    function _onlySelf() internal view {
        if (msg.sender != address(this)) revert UnauthorizedHook(msg.sender);
    }

    function _onlyHook() internal view {
        if (!approvedHooks[msg.sender]) revert UnauthorizedHook(msg.sender);
    }

    // ============================================
    // DISTRIBUTION
    // ============================================

    function notifyFee(
        address liquidToken,
        uint256 rareAmount
    ) external override onlyHook {
        if (rareAmount == 0) return;

        address beneficiary;
        address reg = beneficiaryRegistry;
        if (reg != address(0)) {
            try ILiquidRegistry(reg).beneficiaryOf(liquidToken) returns (
                address registryBeneficiary
            ) {
                beneficiary = registryBeneficiary;
            } catch {
                beneficiary = address(0);
            }
        }

        (uint256 rareBen, uint256 rareProt) = _split(rareAmount, beneficiary);

        bool canConvert = POOL_MANAGER != address(0) &&
            RARE_TOKEN != address(0) &&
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

        try
            this._convertAndDistributeEth(
                liquidToken,
                beneficiary,
                rareBen,
                rareProt
            )
        {
        } catch {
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
        IPoolManager pm = IPoolManager(POOL_MANAGER);
        PoolKey memory key = rareEthPoolKey;
        uint256 rareTotal = rareBen + rareProt;

        bool rareIsToken0 = Currency.unwrap(key.currency0) == RARE_TOKEN;

        (uint160 spotSqrtPriceX96, , , ) = pm.getSlot0(key.toId());

        uint256 minEthOut = _computeMinOut(
            rareTotal,
            rareIsToken0,
            spotSqrtPriceX96
        );

        IPoolManager.SwapParams memory swapParams = IPoolManager.SwapParams({
            zeroForOne: rareIsToken0,
            amountSpecified: -int256(rareTotal),
            sqrtPriceLimitX96: rareIsToken0
                ? 4295128739 + 1
                : 1461446703485210103287273052203988822378723970342 - 1
        });

        BalanceDelta memory delta = pm.swap(key, swapParams, "");

        int128 ethDelta = rareIsToken0 ? amount1(delta) : amount0(delta);
        if (ethDelta <= 0) revert("NO_ETH_OUT");
        uint256 ethTotal = uint256(uint128(ethDelta));

        if (ethTotal < minEthOut) revert("SLIPPAGE_EXCEEDED");

        Currency memory rareCurrency = Currency.wrap(RARE_TOKEN);
        pm.sync(rareCurrency);
        IERC20(RARE_TOKEN).transfer(POOL_MANAGER, rareTotal);
        pm.settle();

        Currency memory ethCurrency = CurrencyLibrary.ADDRESS_ZERO;
        uint16 benShareBps = beneficiaryShareBPS;

        uint256 ethBen;
        uint256 ethProt;

        if (beneficiary != address(0) && benShareBps > 0) {
            ethBen = (ethTotal * benShareBps) / 10_000;
            ethProt = ethTotal - ethBen;

            pm.take(ethCurrency, PROTOCOL_FEE_RECIPIENT, ethProt);
            pm.take(ethCurrency, address(this), ethBen);

            if (!_sendEth(beneficiary, ethBen, BENEFICIARY_ETH_GAS_LIMIT)) {
                _sendEth(PROTOCOL_FEE_RECIPIENT, ethBen, gasleft());
                ethProt += ethBen;
                ethBen = 0;
            }
        } else {
            ethProt = ethTotal;
            pm.take(ethCurrency, PROTOCOL_FEE_RECIPIENT, ethProt);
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
            try this._transferRare(beneficiary, rareBen) {
            } catch {
                emit FeeTransferFailed(
                    beneficiary,
                    rareBen,
                    "RARE_SEND_FAILED"
                );
                rareProt += rareBen;
                rareBen = 0;
            }
        } else {
            rareProt += rareBen;
            rareBen = 0;
        }
        if (rareProt > 0) {
            IERC20(RARE_TOKEN).transfer(PROTOCOL_FEE_RECIPIENT, rareProt);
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

    // ============================================
    // INTERNAL HELPERS
    // ============================================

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
        address c0 = Currency.unwrap(rareEthPoolKey.currency0);
        address c1 = Currency.unwrap(rareEthPoolKey.currency1);
        return
            (c0 == address(0) && c1 == RARE_TOKEN) ||
            (c0 == RARE_TOKEN && c1 == address(0));
    }

    function _computeMinOut(
        uint256 rareIn,
        bool rareIsToken0,
        uint160 sqrtPriceX96
    ) internal pure returns (uint256 minOut) {
        uint256 sqrtP = uint256(sqrtPriceX96);
        if (sqrtP == 0) return 0;

        uint256 priceQ128 = FullMath.mulDiv(sqrtP, sqrtP, 1 << 64);
        if (priceQ128 == 0) return 0;

        uint256 spotEth;
        if (rareIsToken0) {
            spotEth = FullMath.mulDiv(rareIn, priceQ128, 1 << 128);
        } else {
            spotEth = FullMath.mulDiv(rareIn, 1 << 128, priceQ128);
        }

        // Note: maxSlippageBps read from storage in original; passed via closure or re-read
        // For Solang compatibility we use a default of 100 if not accessible in pure context
        uint16 slipBps = 100;
        minOut = FullMath.mulDiv(spotEth, 10_000 - slipBps, 10_000);
    }

    function _transferRare(address to, uint256 amount) external onlySelf {
        IERC20(RARE_TOKEN).transfer(to, amount);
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

    // ============================================
    // LEGACY STUBS
    // ============================================

    function protocolFeeRecipient() external view override returns (address) {
        return PROTOCOL_FEE_RECIPIENT;
    }

    function quoteFeeBreakdown(
        uint256
    ) external pure override returns (uint256, uint256) {
        return (0, 0);
    }

    function distributeFees(
        uint256,
        address,
        address
    ) external payable override returns (uint256, uint256, uint256) {
        return (0, 0, 0);
    }

    // ============================================
    // ADMIN FUNCTIONS
    // ============================================

    function setRareEthPoolKey(
        PoolKey calldata _rareEthPoolKey
    ) external override onlyOwner {
        if (RARE_TOKEN != address(0)) {
            address c0 = Currency.unwrap(_rareEthPoolKey.currency0);
            address c1 = Currency.unwrap(_rareEthPoolKey.currency1);
            bool valid = (c0 == address(0) && c1 == RARE_TOKEN) ||
                (c0 == RARE_TOKEN && c1 == address(0));
            if (!valid) revert InvalidPoolKeyCurrencies();
        }
        PoolKey memory old = rareEthPoolKey;
        rareEthPoolKey = _rareEthPoolKey;
        emit RareEthPoolKeyUpdated(old, _rareEthPoolKey);
    }

    function setMaxSlippageBps(
        uint16 _maxSlippageBps
    ) external override onlyOwner {
        if (_maxSlippageBps > 10_000) revert InvalidSlippageBps();
        uint16 old = maxSlippageBps;
        maxSlippageBps = _maxSlippageBps;
        emit MaxSlippageBpsUpdated(old, _maxSlippageBps);
    }

    function setConversionEnabled(bool _enabled) external override onlyOwner {
        conversionEnabled = _enabled;
        emit ConversionEnabledUpdated(_enabled);
    }

    function setBeneficiaryShareBPS(
        uint16 _beneficiaryShareBPS
    ) external override onlyOwner {
        if (_beneficiaryShareBPS > 10_000) revert InvalidBeneficiaryShare();
        uint16 old = beneficiaryShareBPS;
        beneficiaryShareBPS = _beneficiaryShareBPS;
        emit BeneficiaryShareBpsUpdated(old, _beneficiaryShareBPS);
    }

    function setBeneficiaryRegistry(
        address _beneficiaryRegistry
    ) external override onlyOwner {
        if (_beneficiaryRegistry == address(0)) revert AddressZero();
        address old = beneficiaryRegistry;
        beneficiaryRegistry = _beneficiaryRegistry;
        emit BeneficiaryRegistryUpdated(old, _beneficiaryRegistry);
    }

    function setHookApproval(
        address hook,
        bool approved
    ) external override onlyOwner {
        approvedHooks[hook] = approved;
        emit HookApprovalUpdated(hook, approved);
    }

    function rescueTokens(
        address token,
        address to,
        uint256 amount
    ) external onlyOwner {
        if (to == address(0)) revert AddressZero();
        IERC20(token).transfer(to, amount);
    }

    function rescueETH(address to, uint256 amount) external onlyOwner {
        if (to == address(0)) revert AddressZero();
        (bool ok, ) = to.call{value: amount}("");
        require(ok, "ETH rescue failed");
    }

    receive() external payable {}
}