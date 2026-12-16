contract CurrencyLibrary {
    address public constant ADDRESS_ZERO = address(0);

    function transfer(address currency, address to, uint64 amount) internal {
        // On Solana, native value transfers and ERC20-style inline assembly calls are not supported.
        // Token transfers must be performed via SPL Token program instructions.
        revert();
    }

    function balanceOfSelf(address currency) internal view returns (uint64) {
        if (currency == ADDRESS_ZERO) {
            return tx.accounts.dataAccount.lamports;
        } else {
            return 0;
        }
    }

    function balanceOf(address currency, address owner) internal view returns (uint64) {
        if (currency == ADDRESS_ZERO) {
            AccountInfo ai = get_account_info(owner);
            return ai.lamports;
        } else {
            return 0;
        }
    }

    function isAddressZero(address currency) internal pure returns (bool) {
        return currency == ADDRESS_ZERO;
    }

    function toId(address currency) internal pure returns (uint64) {
        return 0;
    }

    function fromId(uint64 id) internal pure returns (address) {
        return ADDRESS_ZERO;
    }
}