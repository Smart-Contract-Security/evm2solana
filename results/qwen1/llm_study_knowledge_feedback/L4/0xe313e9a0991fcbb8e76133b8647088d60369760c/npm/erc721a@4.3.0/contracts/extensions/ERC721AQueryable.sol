contract ERC721AQueryable {
    struct TokenOwnership {
        address addr;
        uint64 startTimestamp;
        bool burned;
        uint64 extraData;
    }

    uint64 private _startTokenIdValue;
    uint64 private _sequentialUpToValue;
    uint64 private _nextTokenIdValue;
    mapping(uint64 => TokenOwnership) private _ownerships;
    mapping(address => uint64) private _balances;

    function _startTokenId() internal view returns (uint64) {
        return _startTokenIdValue;
    }

    function _sequentialUpTo() internal view returns (uint64) {
        return _sequentialUpToValue;
    }

    function _nextTokenId() internal view returns (uint64) {
        return _nextTokenIdValue;
    }

    function _ownershipIsInitialized(uint64 tokenId) internal view returns (bool) {
        return _ownerships[tokenId].addr != address(0) || _ownerships[tokenId].burned;
    }

    function _ownershipAt(uint64 tokenId) internal view returns (TokenOwnership memory) {
        return _ownerships[tokenId];
    }

    function balanceOf(address owner) public view virtual returns (uint64) {
        return _balances[owner];
    }

    function explicitOwnershipOf(uint64 tokenId)
        public
        view
        virtual
        returns (TokenOwnership memory ownership)
    {
        if (tokenId >= _startTokenId()) {
            if (tokenId > _sequentialUpTo()) return _ownershipAt(tokenId);

            if (tokenId < _nextTokenId()) {
                while (!_ownershipIsInitialized(tokenId)) --tokenId;
                return _ownershipAt(tokenId);
            }
        }
    }

    function explicitOwnershipsOf(uint64[] calldata tokenIds)
        external
        view
        virtual
        returns (TokenOwnership[] memory)
    {
        TokenOwnership[] memory ownerships = new TokenOwnership[](tokenIds.length);
        for (uint64 i = 0; i < tokenIds.length; i++) {
            ownerships[i] = explicitOwnershipOf(tokenIds[i]);
        }
        return ownerships;
    }

    function tokensOfOwnerIn(
        address owner,
        uint64 start,
        uint64 stop
    ) external view virtual returns (uint64[] memory) {
        return _tokensOfOwnerIn(owner, start, stop);
    }

    function tokensOfOwner(address owner) external view virtual returns (uint64[] memory) {
        require(_sequentialUpTo() == type(uint64).max);
        uint64 start = _startTokenId();
        uint64 stop = _nextTokenId();
        uint64[] memory tokenIds;
        if (start != stop) tokenIds = _tokensOfOwnerIn(owner, start, stop);
        return tokenIds;
    }

    function _tokensOfOwnerIn(
        address owner,
        uint64 start,
        uint64 stop
    ) private view returns (uint64[] memory) {
        require(start < stop);
        if (start < _startTokenId()) start = _startTokenId();
        uint64 nextTokenId = _nextTokenId();
        uint64 stopLimit = _sequentialUpTo() != type(uint64).max ? stop : nextTokenId;
        if (stop >= stopLimit) stop = stopLimit;
        uint64 tokenIdsMaxLength = balanceOf(owner);
        if (start >= stop) tokenIdsMaxLength = 0;
        if (tokenIdsMaxLength != 0) {
            if (stop - start <= tokenIdsMaxLength) tokenIdsMaxLength = stop - start;
            uint64[] memory tokenIds = new uint64[](tokenIdsMaxLength);
            TokenOwnership memory ownership = explicitOwnershipOf(start);
            address currOwnershipAddr = address(0);
            if (!ownership.burned) currOwnershipAddr = ownership.addr;
            uint64 tokenIdsIdx = 0;
            do {
                if (_sequentialUpTo() != type(uint64).max) {
                    if (start == nextTokenId) start = _sequentialUpTo() + 1;
                    if (start > _sequentialUpTo()) currOwnershipAddr = address(0);
                }
                ownership = _ownershipAt(start);
                if (!ownership.burned) {
                    if (ownership.addr != address(0)) {
                        currOwnershipAddr = ownership.addr;
                    }
                    if (currOwnershipAddr == owner) {
                        tokenIds[tokenIdsIdx] = start;
                        tokenIdsIdx++;
                    }
                } else {
                    currOwnershipAddr = address(0);
                }
                start++;
            } while (!(start == stop || tokenIdsIdx == tokenIdsMaxLength));
            uint64[] memory result = new uint64[](tokenIdsIdx);
            for (uint64 i = 0; i < tokenIdsIdx; i++) {
                result[i] = tokenIds[i];
            }
            return result;
        }
        return new uint64[](0);
    }
}