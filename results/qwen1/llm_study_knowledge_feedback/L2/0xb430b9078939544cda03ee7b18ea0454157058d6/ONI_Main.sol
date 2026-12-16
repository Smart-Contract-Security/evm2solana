// SPDX-License-Identifier: MIT

import 'solana';

/// @title ONI

/// @notice 4,444 Fully On-Chain Generative Low Poly Demons · Solana
//
//   ██████╗ ███╗   ██╗██╗
//  ██╔═══██╗████╗  ██║██║
//  ██║   ██║██╔██╗ ██║██║
//  ██║   ██║██║╚██╗██║██║
//  ╚██████╔╝██║ ╚████║██║
//   ╚═════╝ ╚═╝  ╚═══╝╚═╝
//
//  4,444 On-Chain Low Poly Demons · Solana

@program_id("11111111111111111111111111111112")
contract ONIMain {
    event Transfer(address from, address to, uint64 id);
    event Approval(address owner, address approved, uint64 id);
    event ApprovalForAll(address owner, address op, bool approved);
    event Minted(address to, uint64 id);
    event Paused(address by);
    event Unpaused(address by);
    event RoyaltyUpdated(uint64 oldBps, uint64 newBps);
    event OwnershipTransferred(address oldOwner, address newOwner);
    event PriceUpdated(uint64 oldPrice, uint64 newPrice);
    event RendererUpdated(uint8 index, address newRenderer);
    event Burned(address from, uint64 id);

    string public constant VERSION = "1.0.0";
    uint64 public constant MAX_SUPPLY  = 4444;
    uint64 public constant FREE_SUPPLY = 3777;
    uint64 public constant MAX_PAID    = 667;

    address private _owner;
    address private _r1;
    address private _r2;
    address private _r3;
    address private _r3b;
    address private _r4;

    uint64 private _totalMinted;
    uint64 private _totalFreeMinted;
    uint64 private _totalPaidMinted;
    bool    private _paused;
    uint64 private _royaltyBps = 400;
    uint64 private _mintPrice  = 100000;

    mapping(uint64 => address) private _owners;
    mapping(address => uint64) private _balances;
    mapping(uint64 => address) private _approved;
    mapping(address => mapping(address => bool)) private _approvedAll;
    mapping(address => bool) public freeMinted;
    mapping(uint64 => bool) private _burned;

    @payer(payerAccount)
    @space(10240)
    constructor(@mutableSigner payerAccount, address r1_, address r2_, address r3_, address r3b_, address r4_) {
        _owner = payerAccount;
        _r1 = r1_; _r2 = r2_; _r3 = r3_; _r3b = r3b_; _r4 = r4_;
    }

    modifier onlyOwner() { require(tx.accounts.payer.key == _owner, "NotOwner"); _; }

    function freemint() external {
        address caller = tx.accounts.payer.key;
        require(!_paused, "ContractPaused");
        require(caller != address(0), "ZeroAddress");
        require(!freeMinted[caller], "AlreadyFreeMinted");
        require(_totalFreeMinted < FREE_SUPPLY, "FreeSoldOut");
        require(_totalMinted < MAX_SUPPLY, "SoldOut");
        freeMinted[caller] = true;
        unchecked { _totalFreeMinted++; }
        _mint(caller);
    }

    function mint(uint64 qty) external {
        address caller = tx.accounts.payer.key;
        require(!_paused, "ContractPaused");
        require(qty > 0 && qty <= 20, "BadQty");
        require(_totalPaidMinted + qty <= MAX_PAID, "SoldOut");
        require(_totalMinted + qty <= MAX_SUPPLY, "SoldOut");
        for (uint64 i = 0; i < qty;) { _mint(caller); unchecked { ++i; } }
        unchecked { _totalPaidMinted += qty; }
    }

    function airdrop(address[] calldata tos) external onlyOwner {
        for (uint64 i = 0; i < tos.length;) {
            require(_totalMinted < MAX_SUPPLY, "SoldOut");
            require(tos[i] != address(0), "ZeroAddress");
            _mint(tos[i]);
            unchecked { ++i; }
        }
    }

    function burn(uint64 id) external {
        address caller = tx.accounts.payer.key;
        require(ownerOf(id) == caller, "NoAuth");
        _burned[id] = true;
        unchecked { _balances[caller]--; }
        delete _owners[id];
        delete _approved[id];
        emit Transfer(caller, address(0), id);
        emit Burned(caller, id);
    }

    function _mint(address to) private {
        uint64 id = _totalMinted;
        _owners[id] = to;
        unchecked { _balances[to]++; _totalMinted++; }
        emit Transfer(address(0), to, id);
        emit Minted(to, id);
    }

    function totalSupply() public view returns (uint64) { return _totalMinted; }
    function totalFreeMinted() public view returns (uint64) { return _totalFreeMinted; }
    function totalPaidMinted() public view returns (uint64) { return _totalPaidMinted; }
    function freeRemaining() public view returns (uint64) { return FREE_SUPPLY - _totalFreeMinted; }
    function paidRemaining() public view returns (uint64) { return MAX_PAID - _totalPaidMinted; }
    function mintPrice() public view returns (uint64) { return _mintPrice; }
    function isPaused() public view returns (bool) { return _paused; }
    function owner() public view returns (address) { return _owner; }
    function name() public pure returns (string memory) { return "ONI"; }
    function symbol() public pure returns (string memory) { return "ONI"; }
    function tokenExists(uint64 id) public view returns (bool) { return id < _totalMinted && !_burned[id]; }
    function isBurned(uint64 id) public view returns (bool) { return _burned[id]; }

    function ownerOf(uint64 id) public view returns (address o) {
        require(id < _totalMinted && !_burned[id], "NoToken");
        for (uint64 i = id;;) {
            o = _owners[i];
            if (o != address(0)) return o;
            unchecked { --i; }
        }
    }

    function balanceOf(address a) public view returns (uint64) { return _balances[a]; }
    function getApproved(uint64 id) public view returns (address) {
        require(tokenExists(id), "NoToken");
        return _approved[id];
    }
    function isApprovedForAll(address a, address b) public view returns (bool) { return _approvedAll[a][b]; }

    function tokensOfOwner(address addr) public view returns (uint64[] memory) {
        uint64 bal = _balances[addr];
        uint64[] memory tokens = new uint64[](bal);
        uint64 idx;
        for (uint64 i = 0; i < _totalMinted && idx < bal;) {
            if (tokenExists(i) && ownerOf(i) == addr) {
                tokens[idx] = i;
                unchecked { idx++; }
            }
            unchecked { ++i; }
        }
        return tokens;
    }

    function contractURI() public view returns (string memory) {
        return string(abi.encodePacked(
            'data:application/json,{"name":"ONI","description":"4,444 fully on-chain generative low poly demons on Solana. No IPFS. No servers. Pure on-chain art.","external_link":"https://oni.xyz","seller_fee_basis_points":',
            _n(_royaltyBps),
            ',"fee_recipient":"0x',_toHex(_owner),'"}'));
    }

    function _toHex(address v) internal pure returns (string memory) {
        bytes memory s = new bytes(64);
        for (uint64 i = 0; i < 32;) {
            uint8 b = uint8(v[i]);
            s[i*2]   = _hexChar(b >> 4);
            s[i*2+1] = _hexChar(b & 0xf);
            unchecked { ++i; }
        }
        return string(s);
    }

    function _hexChar(uint8 v) internal pure returns (bytes1) {
        return v < 10 ? bytes1(48 + v) : bytes1(87 + v);
    }

    function _n(uint64 v) internal pure returns (string memory) {
        if (v == 0) return "0";
        uint64 tmp = v; uint64 len;
        while (tmp != 0) { len++; tmp /= 10; }
        bytes memory buf = new bytes(len);
        while (v != 0) { buf[--len] = bytes1(uint8(48 + v % 10)); v /= 10; }
        return string(buf);
    }

    function approve(address to, uint64 id) public {
        address caller = tx.accounts.payer.key;
        address o = ownerOf(id);
        require(caller == o || _approvedAll[o][caller], "NoAuth");
        _approved[id] = to;
        emit Approval(o, to, id);
    }

    function setApprovalForAll(address op, bool ok) public {
        address caller = tx.accounts.payer.key;
        _approvedAll[caller][op] = ok;
        emit ApprovalForAll(caller, op, ok);
    }

    function transferFrom(address f, address t, uint64 id) public { _xfer(tx.accounts.payer.key, f, t, id); }
    function safeTransferFrom(address f, address t, uint64 id) public { _xfer(tx.accounts.payer.key, f, t, id); }
    function safeTransferFrom(address f, address t, uint64 id, bytes calldata) public { _xfer(tx.accounts.payer.key, f, t, id); }

    function _xfer(address caller, address f, address t, uint64 id) private {
        require(ownerOf(id) == f, "BadXfer");
        require(caller == f || _approvedAll[f][caller] || _approved[id] == caller, "NoAuth");
        require(t != address(0), "ZeroAddress");
        delete _approved[id];
        unchecked { --_balances[f]; ++_balances[t]; }
        _owners[id] = t;
        uint64 nx = id + 1;
        if (nx < _totalMinted && _owners[nx] == address(0)) _owners[nx] = f;
        emit Transfer(f, t, id);
    }

    function setPaused(bool p) external onlyOwner {
        address caller = tx.accounts.payer.key;
        _paused = p;
        if (p) emit Paused(caller);
        else emit Unpaused(caller);
    }

    function setPrice(uint64 price) external onlyOwner {
        emit PriceUpdated(_mintPrice, price);
        _mintPrice = price;
    }

    function setRoyalty(uint64 bps) external onlyOwner {
        require(bps <= 1000, "InvalidRoyalty");
        emit RoyaltyUpdated(_royaltyBps, bps);
        _royaltyBps = bps;
    }

    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "ZeroAddress");
        emit OwnershipTransferred(_owner, newOwner);
        _owner = newOwner;
    }

    function setRenderer(uint8 index, address renderer) external onlyOwner {
        if (index == 1) _r1 = renderer;
        else if (index == 2) _r2 = renderer;
        else if (index == 3) _r3 = renderer;
        else if (index == 3) _r3b = renderer;
        else if (index == 4) _r4 = renderer;
        emit RendererUpdated(index, renderer);
    }

    function supportsInterface(bytes4 x) public pure returns (bool) {
        return x == 0x01ffc9a7 || x == 0x80ac58cd || x == 0x5b5e139f || x == 0x2a55205a;
    }

    function tokenURI(uint64 id) public view returns (string memory) {
        require(tokenExists(id), "NoToken");
        return string(abi.encodePacked('data:application/json,{"name":"ONI #', _n(id), '"}'));
    }
}