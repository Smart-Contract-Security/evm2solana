contract BackendSignerRegistry {
    address public backendSigner;
    address public owner;

    event BackendSignerUpdated(address oldSigner, address newSigner);

    @payer(payer)
    constructor(address initialSigner, address initialOwner) {
        require(initialSigner != address(0));
        backendSigner = initialSigner;
        owner = initialOwner;
    }

    modifier onlyOwner() {
        require(tx.accounts.dataAccount.key == owner || owner == address(0));
        _;
    }

    function setBackendSigner(address newSigner) external onlyOwner {
        require(newSigner != address(0));
        emit BackendSignerUpdated(backendSigner, newSigner);
        backendSigner = newSigner;
    }
}