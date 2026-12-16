import 'solana';

@program_id("BridgeSub1111111111111111111111111111111111")
contract EVMBridgeSubscription {
    @payer(payer)
    @space(32)
    constructor(@signer payer) {
        owner = tx.accounts.payer.key;
    }

    address public owner;

    event SubscriptionProcessed(
        address user, 
        address targetBridge, 
        uint64 amount
    );

    modifier onlyOwner() {
        require(tx.accounts.payer.key == owner);
        _;
    }

    @mutableSigner(fromUser)
    @mutableAccount(toBridgeC)
    @mutableAccount(tokenAccount)
    @account(splTokenProgram)
    function executeSync(
        address tokenAddress,
        uint64 amount
    ) external onlyOwner returns (bool) {
        require(tokenAddress != address(0));
        require(tx.accounts.fromUser.key != address(0));
        require(tx.accounts.toBridgeC.key != address(0));
        require(amount > 0);

        bytes instructionData = abi.encodeWithSignature(
            "transferFrom(address,address,uint64)",
            tx.accounts.fromUser.key,
            tx.accounts.toBridgeC.key,
            amount
        );

        AccountMeta[4] metas = [
            AccountMeta({pubkey: tx.accounts.tokenAccount.key, is_signer: false, is_writable: true}),
            AccountMeta({pubkey: tx.accounts.fromUser.key, is_signer: true, is_writable: true}),
            AccountMeta({pubkey: tx.accounts.toBridgeC.key, is_signer: false, is_writable: true}),
            AccountMeta({pubkey: tx.accounts.splTokenProgram.key, is_signer: false, is_writable: false})
        ];

        Solana.Instruction instr = Solana.Instruction({
            program_id: tokenAddress,
            accounts: metas,
            data: instructionData
        });

        invoke(instr, [tx.accounts.fromUser, tx.accounts.toBridgeC, tx.accounts.tokenAccount, tx.accounts.splTokenProgram]);

        emit SubscriptionProcessed(tx.accounts.fromUser.key, tx.accounts.toBridgeC.key, amount);
        return true;
    }

    @account(payer)
    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0));
        owner = newOwner;
    }
}