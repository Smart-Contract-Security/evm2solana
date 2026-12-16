@program_id("Ownab1e111111111111111111111111111111111111")
contract Ownable {
    address private _ownerAddr;

    event AdminChanged(address previousAdmin, address newAdmin);

    @payer(payer)
    @space(32)
    constructor(@mutableSigner payer) {
        _ownerAddr = payer.key;
    }

    function owner() public view returns (address) {
        return _ownerAddr;
    }

    function setOwner(address newOwner) external {
        require(tx.accounts.payer.key == _ownerAddr);
        emit AdminChanged(_ownerAddr, newOwner);
        _ownerAddr = newOwner;
    }
}