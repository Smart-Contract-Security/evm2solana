abstract contract TransferValidation {

    function _msgSender() internal view virtual returns (address) {
        return tx.accounts.dataAccount.key;
    }

    function _validateBeforeTransfer(address from, address to, uint64 tokenId) internal virtual {
        bool fromZeroAddress = from == address(0);
        bool toZeroAddress = to == address(0);

        if(fromZeroAddress && toZeroAddress) {
            revert();
        } else if(fromZeroAddress) {
            _preValidateMint(_msgSender(), to, tokenId, 0);
        } else if(toZeroAddress) {
            _preValidateBurn(_msgSender(), from, tokenId, 0);
        } else {
            _preValidateTransfer(_msgSender(), from, to, tokenId, 0);
        }
    }

    function _validateAfterTransfer(address from, address to, uint64 tokenId) internal virtual {
        bool fromZeroAddress = from == address(0);
        bool toZeroAddress = to == address(0);

        if(fromZeroAddress && toZeroAddress) {
            revert();
        } else if(fromZeroAddress) {
            _postValidateMint(_msgSender(), to, tokenId, 0);
        } else if(toZeroAddress) {
            _postValidateBurn(_msgSender(), from, tokenId, 0);
        } else {
            _postValidateTransfer(_msgSender(), from, to, tokenId, 0);
        }
    }

    function _preValidateMint(address caller, address to, uint64 tokenId, uint64 value) internal virtual {}

    function _postValidateMint(address caller, address to, uint64 tokenId, uint64 value) internal virtual {}

    function _preValidateBurn(address caller, address from, uint64 tokenId, uint64 value) internal virtual {}

    function _postValidateBurn(address caller, address from, uint64 tokenId, uint64 value) internal virtual {}

    function _preValidateTransfer(address caller, address from, address to, uint64 tokenId, uint64 value) internal virtual {}

    function _postValidateTransfer(address caller, address from, address to, uint64 tokenId, uint64 value) internal virtual {}
}