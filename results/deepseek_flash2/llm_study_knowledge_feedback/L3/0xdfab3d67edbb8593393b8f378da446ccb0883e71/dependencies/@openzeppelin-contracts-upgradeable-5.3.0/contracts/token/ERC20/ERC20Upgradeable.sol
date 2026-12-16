// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.3.0) (token/ERC20/ERC20.sol)

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {IERC20Metadata} from "@openzeppelin/contracts/token/ERC20/extensions/IERC20Metadata.sol";

abstract contract ERC20Upgradeable is IERC20, IERC20Metadata {
    struct ERC20Storage {
        mapping(address account => uint256) _balances;
        mapping(address account => mapping(address spender => uint256)) _allowances;
        uint256 _totalSupply;
        string _name;
        string _symbol;
    }

    bytes32 private constant ERC20StorageLocation = 0x52c63247e1f47db19d5ce0460030c497f067ca4cebf71ba98eeadabe20bace00;

    function _getERC20Storage() private pure returns (ERC20Storage storage $) {
        bytes32 slot = ERC20StorageLocation;
        assembly {
            $.slot := slot
        }
    }

    function __ERC20_init(string memory name_, string memory symbol_) internal {
        __ERC20_init_unchained(name_, symbol_);
    }

    function __ERC20_init_unchained(string memory name_, string memory symbol_) internal {
        ERC20Storage storage $ = _getERC20Storage();
        $._name = name_;
        $._symbol = symbol_;
    }

    function name() public view virtual returns (string memory) {
        ERC20Storage storage $ = _getERC20Storage();
        return $._name;
    }

    function symbol() public view virtual returns (string memory) {
        ERC20Storage storage $ = _getERC20Storage();
        return $._symbol;
    }

    function decimals() public view virtual returns (uint8) {
        return 18;
    }

    function totalSupply() public view virtual returns (uint64) {
        ERC20Storage storage $ = _getERC20Storage();
        return uint64($._totalSupply);
    }

    function balanceOf(address account) public view virtual returns (uint64) {
        ERC20Storage storage $ = _getERC20Storage();
        return uint64($._balances[account]);
    }

    function transfer(address to, uint64 value) public virtual returns (bool) {
        address owner = _msgSender();
        _transfer(owner, to, uint64(value));
        return true;
    }

    function allowance(address owner, address spender) public view virtual returns (uint64) {
        ERC20Storage storage $ = _getERC20Storage();
        return uint64($._allowances[owner][spender]);
    }

    function approve(address spender, uint64 value) public virtual returns (bool) {
        address owner = _msgSender();
        _approve(owner, spender, uint64(value));
        return true;
    }

    function transferFrom(address from, address to, uint64 value) public virtual returns (bool) {
        address spender = _msgSender();
        _spendAllowance(from, spender, uint64(value));
        _transfer(from, to, uint64(value));
        return true;
    }

    function _transfer(address from, address to, uint64 value) internal {
        if (from == address(0)) {
            revert("ERC20InvalidSender");
        }
        if (to == address(0)) {
            revert("ERC20InvalidReceiver");
        }
        _update(from, to, uint64(value));
    }

    function _update(address from, address to, uint64 value) internal virtual {
        ERC20Storage storage $ = _getERC20Storage();
        if (from == address(0)) {
            $._totalSupply += uint64(value);
        } else {
            uint64 fromBalance = uint64($._balances[from]);
            if (fromBalance < value) {
                revert("ERC20InsufficientBalance");
            }
            unchecked {
                $._balances[from] = fromBalance - value;
            }
        }

        if (to == address(0)) {
            unchecked {
                $._totalSupply -= uint64(value);
            }
        } else {
            unchecked {
                $._balances[to] += uint64(value);
            }
        }

        emit Transfer(from, to, uint64(value));
    }

    function _mint(address account, uint64 value) internal {
        if (account == address(0)) {
            revert("ERC20InvalidReceiver");
        }
        _update(address(0), account, uint64(value));
    }

    function _burn(address account, uint64 value) internal {
        if (account == address(0)) {
            revert("ERC20InvalidSender");
        }
        _update(account, address(0), uint64(value));
    }

    function _approve(address owner, address spender, uint64 value) internal {
        _approve(owner, spender, uint64(value), true);
    }

    function _approve(address owner, address spender, uint64 value, bool emitEvent) internal virtual {
        ERC20Storage storage $ = _getERC20Storage();
        if (owner == address(0)) {
            revert("ERC20InvalidApprover");
        }
        if (spender == address(0)) {
            revert("ERC20InvalidSpender");
        }
        $._allowances[owner][spender] = uint64(value);
        if (emitEvent) {
            emit Approval(owner, spender, uint64(value));
        }
    }

    function _spendAllowance(address owner, address spender, uint64 value) internal virtual {
        uint64 currentAllowance = uint64(allowance(owner, spender));
        if (currentAllowance < type(uint64).max) {
            if (currentAllowance < value) {
                revert("ERC20InsufficientAllowance");
            }
            unchecked {
                _approve(owner, spender, currentAllowance - value, false);
            }
        }
    }

    function _msgSender() internal view virtual returns (address) {
        return tx.accounts.signer.key;
    }
}