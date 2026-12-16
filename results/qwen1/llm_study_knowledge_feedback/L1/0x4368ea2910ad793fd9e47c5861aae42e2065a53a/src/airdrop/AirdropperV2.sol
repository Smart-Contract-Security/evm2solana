contract AirdropperV2 {
    address private _owner;

    constructor() {
        _owner = tx.accounts.dataAccount.key;
    }

    modifier onlyOwner() {
        require(tx.accounts.dataAccount.key == _owner);
        _;
    }

    function owner() public view returns (address) {
        return _owner;
    }

    @mutableSigner(payer)
    @account(tokenProgram)
    @account(sourceTokenAccount)
    @account(destinationTokenAccount)
    function airdropTokens(
        address token,
        address[] calldata recipients,
        uint64[] calldata amounts
    ) external onlyOwner {
        uint64 length = uint64(recipients.length);
        for (uint64 i = 0; i < length; i++) {
            // SPL Token transferFrom logic would be invoked here via CPI
            // using the provided account annotations.
        }
    }
}