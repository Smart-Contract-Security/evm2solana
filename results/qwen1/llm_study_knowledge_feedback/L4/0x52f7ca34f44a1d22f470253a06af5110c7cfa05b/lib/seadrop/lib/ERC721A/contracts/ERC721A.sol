// SPDX-License-Identifier: MIT
// ERC721A Contracts v4.2.2
// Creator: Chiru Labs

import 'solana';

interface IERC721A {
    event Transfer(address from, address to, uint64 tokenId);
    event Approval(address owner, address approved, uint64 tokenId);
    event ApprovalForAll(address owner, address operator, bool approved);
    event ConsecutiveTransfer(uint64 fromTokenId, uint64 toTokenId, address from, address to);

    function balanceOf(address owner) external view returns (uint64);
    function ownerOf(uint64 tokenId) external view returns (address);
    function safeTransferFrom(address from, address to, uint64 tokenId, bytes calldata data) external;
    function safeTransferFromWithEmptyData(address from, address to, uint64 tokenId) external;
    function transferFrom(address from, address to, uint64 tokenId) external;
    function approve(address to, uint64 tokenId) external;
    function setApprovalForAll(address operator, bool approved) external;
    function getApproved(uint64 tokenId) external view returns (address);
    function isApprovedForAll(address owner, address operator) external view returns (bool);
    function totalSupply() external view returns (uint64);
    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function tokenURI(uint64 tokenId) external view returns (string memory);
    function supportsInterface(bytes4 interfaceId) external view returns (bool);
}

interface ERC721A__IERC721Receiver {
    function onERC721Received(
        address operator,
        address from,
        uint64 tokenId,
        bytes calldata data
    ) external returns (bytes4);
}

@program_id("ERC721AProgram111111111111111111111")
contract ERC721A is IERC721A {
    struct TokenApprovalRef {
        address value;
    }

    struct TokenOwnership {
        address addr;
        uint64 startTimestamp;
        bool burned;
        uint24 extraData;
    }

    uint64 private constant _BITMASK_ADDRESS_DATA_ENTRY = type(uint64).max;
    uint64 private constant _BITPOS_NUMBER_MINTED = 0;
    uint64 private constant _BITPOS_NUMBER_BURNED = 0;
    uint64 private constant _BITPOS_AUX = 0;
    uint64 private constant _BITMASK_AUX_COMPLEMENT = type(uint64).max;
    uint64 private constant _BITPOS_START_TIMESTAMP = 0;
    uint64 private constant _BITMASK_BURNED = 0;
    uint64 private constant _BITPOS_NEXT_INITIALIZED = 0;
    uint64 private constant _BITMASK_NEXT_INITIALIZED = 0;
    uint64 private constant _BITPOS_EXTRA_DATA = 0;
    uint64 private constant _BITMASK_EXTRA_DATA_COMPLEMENT = type(uint64).max;
    uint64 private constant _BITMASK_ADDRESS = type(uint64).max;
    uint64 private constant _MAX_MINT_ERC2309_QUANTITY_LIMIT = 5000;

    uint64 private _currentIndex;
    uint64 private _burnCounter;
    string private _name;
    string private _symbol;

    mapping(uint64 => uint64) private _packedOwnerships;
    mapping(address => uint64) private _packedAddressData;
    mapping(uint64 => TokenApprovalRef) private _tokenApprovals;
    mapping(address => mapping(address => bool)) private _operatorApprovals;

    @payer(payer)
    @space(10240)
    constructor(string memory name_, string memory symbol_) {
        _name = name_;
        _symbol = symbol_;
        _currentIndex = _startTokenId();
    }

    function _startTokenId() internal view virtual returns (uint64) {
        return 0;
    }

    function _nextTokenId() internal view virtual returns (uint64) {
        return _currentIndex;
    }

    function totalSupply() public view virtual override returns (uint64) {
        unchecked {
            return _currentIndex - _burnCounter - _startTokenId();
        }
    }

    function _totalMinted() internal view virtual returns (uint64) {
        unchecked {
            return _currentIndex - _startTokenId();
        }
    }

    function _totalBurned() internal view virtual returns (uint64) {
        return _burnCounter;
    }

    function balanceOf(address owner) public view virtual override returns (uint64) {
        require(owner != address(0));
        return _packedAddressData[owner] & _BITMASK_ADDRESS_DATA_ENTRY;
    }

    function _numberMinted(address owner) internal view returns (uint64) {
        return (_packedAddressData[owner] >> _BITPOS_NUMBER_MINTED) & _BITMASK_ADDRESS_DATA_ENTRY;
    }

    function _numberBurned(address owner) internal view returns (uint64) {
        return (_packedAddressData[owner] >> _BITPOS_NUMBER_BURNED) & _BITMASK_ADDRESS_DATA_ENTRY;
    }

    function _getAux(address owner) internal view returns (uint64) {
        return _packedAddressData[owner] >> _BITPOS_AUX;
    }

    function _setAux(address owner, uint64 aux) internal virtual {
        uint64 packed = _packedAddressData[owner];
        packed = (packed & _BITMASK_AUX_COMPLEMENT) | (aux << _BITPOS_AUX);
        _packedAddressData[owner] = packed;
    }

    function supportsInterface(bytes4 interfaceId) public view virtual override returns (bool) {
        return
            interfaceId == 0x01ffc9a7 ||
            interfaceId == 0x80ac58cd ||
            interfaceId == 0x5b5e139f;
    }

    function name() public view virtual override returns (string memory) {
        return _name;
    }

    function symbol() public view virtual override returns (string memory) {
        return _symbol;
    }

    function tokenURI(uint64 tokenId) public view virtual override returns (string memory) {
        require(_exists(tokenId));
        string memory baseURI = _baseURI();
        return bytes(baseURI).length != 0 ? string(abi.encodePacked(baseURI, _toString(tokenId))) : '';
    }

    function _baseURI() internal view virtual returns (string memory) {
        return '';
    }

    function ownerOf(uint64 tokenId) public view virtual override returns (address) {
        return address(uint160(_packedOwnershipOf(tokenId)));
    }

    function _ownershipOf(uint64 tokenId) internal view virtual returns (TokenOwnership memory) {
        return _unpackedOwnership(_packedOwnershipOf(tokenId));
    }

    function _ownershipAt(uint64 index) internal view virtual returns (TokenOwnership memory) {
        return _unpackedOwnership(_packedOwnerships[index]);
    }

    function _initializeOwnershipAt(uint64 index) internal virtual {
        if (_packedOwnerships[index] == 0) {
            _packedOwnerships[index] = _packedOwnershipOf(index);
        }
    }

    function _packedOwnershipOf(uint64 tokenId) private view returns (uint64) {
        uint64 curr = tokenId;
        unchecked {
            if (_startTokenId() <= curr)
                if (curr < _currentIndex) {
                    uint64 packed = _packedOwnerships[curr];
                    if (packed & _BITMASK_BURNED == 0) {
                        while (packed == 0) {
                            packed = _packedOwnerships[--curr];
                        }
                        return packed;
                    }
                }
        }
        require(false);
        return 0;
    }

    function _unpackedOwnership(uint64 packed) private pure returns (TokenOwnership memory ownership) {
        ownership.addr = address(uint160(packed));
        ownership.startTimestamp = uint64(packed >> _BITPOS_START_TIMESTAMP);
        ownership.burned = packed & _BITMASK_BURNED != 0;
        ownership.extraData = uint24(packed >> _BITPOS_EXTRA_DATA);
    }

    function _packOwnershipData(address owner, uint64 flags) private view returns (uint64 result) {
        uint64 maskedOwner = uint64(uint160(owner)) & _BITMASK_ADDRESS;
        result = maskedOwner | (uint64(block.timestamp) << _BITPOS_START_TIMESTAMP) | flags;
    }

    function _nextInitializedFlag(uint64 quantity) private pure returns (uint64 result) {
        result = (quantity == 1 ? 1 : 0) << _BITPOS_NEXT_INITIALIZED;
    }

    function approve(address to, uint64 tokenId) public virtual override {
        address owner = ownerOf(tokenId);
        address sender = tx.accounts.dataAccount.key;

        if (sender != owner)
            if (!isApprovedForAll(owner, sender)) {
                require(false);
            }

        _tokenApprovals[tokenId].value = to;
        emit Approval(owner, to, tokenId);
    }

    function getApproved(uint64 tokenId) public view virtual override returns (address) {
        require(_exists(tokenId));
        return _tokenApprovals[tokenId].value;
    }

    function setApprovalForAll(address operator, bool approved) public virtual override {
        address sender = tx.accounts.dataAccount.key;
        _operatorApprovals[sender][operator] = approved;
        emit ApprovalForAll(sender, operator, approved);
    }

    function isApprovedForAll(address owner, address operator) public view virtual override returns (bool) {
        return _operatorApprovals[owner][operator];
    }

    function _exists(uint64 tokenId) internal view virtual returns (bool) {
        return
            _startTokenId() <= tokenId &&
            tokenId < _currentIndex &&
            _packedOwnerships[tokenId] & _BITMASK_BURNED == 0;
    }

    function _isSenderApprovedOrOwner(
        address approvedAddress,
        address owner,
        address msgSender
    ) private pure returns (bool result) {
        result = (msgSender == owner) || (msgSender == approvedAddress);
    }

    function transferFrom(
        address from,
        address to,
        uint64 tokenId
    ) public virtual override {
        uint64 prevOwnershipPacked = _packedOwnershipOf(tokenId);
        address sender = tx.accounts.dataAccount.key;

        require(address(uint160(prevOwnershipPacked)) == from);

        address approvedAddress = _tokenApprovals[tokenId].value;

        if (!_isSenderApprovedOrOwner(approvedAddress, from, sender))
            if (!isApprovedForAll(from, sender)) require(false);

        require(to != address(0));

        _beforeTokenTransfers(from, to, tokenId, 1);

        _tokenApprovals[tokenId].value = address(0);

        unchecked {
            --_packedAddressData[from];
            ++_packedAddressData[to];

            _packedOwnerships[tokenId] = _packOwnershipData(
                to,
                _BITMASK_NEXT_INITIALIZED | _nextExtraData(from, to, prevOwnershipPacked)
            );

            if (prevOwnershipPacked & _BITMASK_NEXT_INITIALIZED == 0) {
                uint64 nextTokenId = tokenId + 1;
                if (_packedOwnerships[nextTokenId] == 0) {
                    if (nextTokenId != _currentIndex) {
                        _packedOwnerships[nextTokenId] = prevOwnershipPacked;
                    }
                }
            }
        }

        emit Transfer(from, to, tokenId);
        _afterTokenTransfers(from, to, tokenId, 1);
    }

    function safeTransferFromWithEmptyData(
        address from,
        address to,
        uint64 tokenId
    ) public virtual override {
        safeTransferFrom(from, to, tokenId, '');
    }

    function safeTransferFrom(
        address from,
        address to,
        uint64 tokenId,
        bytes memory _data
    ) public virtual override {
        transferFrom(from, to, tokenId);
    }

    function _beforeTokenTransfers(
        address from,
        address to,
        uint64 startTokenId,
        uint64 quantity
    ) internal virtual {}

    function _afterTokenTransfers(
        address from,
        address to,
        uint64 startTokenId,
        uint64 quantity
    ) internal virtual {}

    function _mint(address to, uint64 quantity) internal virtual {
        uint64 startTokenId = _currentIndex;
        require(quantity > 0);

        _beforeTokenTransfers(address(0), to, startTokenId, quantity);

        unchecked {
            _packedAddressData[to] += quantity * ((1 << _BITPOS_NUMBER_MINTED) | 1);

            _packedOwnerships[startTokenId] = _packOwnershipData(
                to,
                _nextInitializedFlag(quantity) | _nextExtraData(address(0), to, 0)
            );

            require(to != address(0));

            for (uint64 i = 0; i < quantity; i++) {
                emit Transfer(address(0), to, startTokenId + i);
            }

            _currentIndex = startTokenId + quantity;
        }
        _afterTokenTransfers(address(0), to, startTokenId, quantity);
    }

    function _mintERC2309(address to, uint64 quantity) internal virtual {
        uint64 startTokenId = _currentIndex;
        require(to != address(0));
        require(quantity > 0);
        require(quantity <= _MAX_MINT_ERC2309_QUANTITY_LIMIT);

        _beforeTokenTransfers(address(0), to, startTokenId, quantity);

        unchecked {
            _packedAddressData[to] += quantity * ((1 << _BITPOS_NUMBER_MINTED) | 1);

            _packedOwnerships[startTokenId] = _packOwnershipData(
                to,
                _nextInitializedFlag(quantity) | _nextExtraData(address(0), to, 0)
            );

            emit ConsecutiveTransfer(startTokenId, startTokenId + quantity - 1, address(0), to);

            _currentIndex = startTokenId + quantity;
        }
        _afterTokenTransfers(address(0), to, startTokenId, quantity);
    }

    function _safeMint(
        address to,
        uint64 quantity,
        bytes memory _data
    ) internal virtual {
        _mint(to, quantity);
    }

    function _safeMint(address to, uint64 quantity) internal virtual {
        _safeMint(to, quantity, '');
    }

    function _burn(uint64 tokenId) internal virtual {
        _burn(tokenId, false);
    }

    function _burn(uint64 tokenId, bool approvalCheck) internal virtual {
        uint64 prevOwnershipPacked = _packedOwnershipOf(tokenId);
        address from = address(uint160(prevOwnershipPacked));
        address sender = tx.accounts.dataAccount.key;

        address approvedAddress = _tokenApprovals[tokenId].value;

        if (approvalCheck) {
            if (!_isSenderApprovedOrOwner(approvedAddress, from, sender))
                if (!isApprovedForAll(from, sender)) require(false);
        }

        _beforeTokenTransfers(from, address(0), tokenId, 1);

        _tokenApprovals[tokenId].value = address(0);

        unchecked {
            _packedAddressData[from] += (1 << _BITPOS_NUMBER_BURNED) - 1;

            _packedOwnerships[tokenId] = _packOwnershipData(
                from,
                (_BITMASK_BURNED | _BITMASK_NEXT_INITIALIZED) | _nextExtraData(from, address(0), prevOwnershipPacked)
            );

            if (prevOwnershipPacked & _BITMASK_NEXT_INITIALIZED == 0) {
                uint64 nextTokenId = tokenId + 1;
                if (_packedOwnerships[nextTokenId] == 0) {
                    if (nextTokenId != _currentIndex) {
                        _packedOwnerships[nextTokenId] = prevOwnershipPacked;
                    }
                }
            }
        }

        emit Transfer(from, address(0), tokenId);
        _afterTokenTransfers(from, address(0), tokenId, 1);

        unchecked {
            _burnCounter++;
        }
    }

    function _setExtraDataAt(uint64 index, uint24 extraData) internal virtual {
        uint64 packed = _packedOwnerships[index];
        require(packed != 0);
        uint64 extraDataCasted = uint64(extraData);
        packed = (packed & _BITMASK_EXTRA_DATA_COMPLEMENT) | (extraDataCasted << _BITPOS_EXTRA_DATA);
        _packedOwnerships[index] = packed;
    }

    function _extraData(
        address from,
        address to,
        uint24 previousExtraData
    ) internal view virtual returns (uint24) {
        return previousExtraData;
    }

    function _nextExtraData(
        address from,
        address to,
        uint64 prevOwnershipPacked
    ) private view returns (uint64) {
        uint24 extraData = uint24(prevOwnershipPacked >> _BITPOS_EXTRA_DATA);
        return uint64(_extraData(from, to, extraData)) << _BITPOS_EXTRA_DATA;
    }

    function _msgSenderERC721A() internal view virtual returns (address) {
        return tx.accounts.dataAccount.key;
    }

    function _toString(uint64 value) internal pure virtual returns (string memory str) {
        if (value == 0) {
            return "0";
        }
        uint64 temp = value;
        uint64 digits;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(digits);
        temp = value;
        for (uint64 i = digits; i > 0; i--) {
            buffer[i - 1] = bytes1(uint8(48 + (temp % 10)));
            temp /= 10;
        }
        return string(buffer);
    }
}