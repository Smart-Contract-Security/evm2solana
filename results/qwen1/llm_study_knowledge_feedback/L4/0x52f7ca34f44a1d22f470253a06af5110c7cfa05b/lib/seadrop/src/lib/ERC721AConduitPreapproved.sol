@program_id("ERC721AConduitPreapproved1111111111111111111111111")
contract ERC721AConduitPreapproved {
    address internal constant _CONDUIT =
        address"1E0049783F008A0085193E00003D00cd54003c71";

    @account({name: "signer", writable: false, signer: true})
    string public name;
    string public symbol;

    mapping(address => mapping(address => bool)) private _operatorApprovals;

    @payer(payer)
    @space(256)
    constructor(
        string memory _name,
        string memory _symbol
    ) {
        name = _name;
        symbol = _symbol;
    }

    function isApprovedForAll(
        address owner,
        address operator
    ) public view virtual returns (bool) {
        if (operator == _CONDUIT) {
            return true;
        }
        return _operatorApprovals[owner][operator];
    }

    @mutableSigner({name: "signer"})
    function setApprovalForAll(address operator, bool approved) public virtual {
        _operatorApprovals[tx.accounts.signer.key][operator] = approved;
    }
}