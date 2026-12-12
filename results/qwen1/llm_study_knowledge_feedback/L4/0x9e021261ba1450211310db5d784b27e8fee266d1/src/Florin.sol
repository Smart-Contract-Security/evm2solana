@program_id("FLorinProgram11111111111111111111111111111111")
contract Florin {
    @account(payer)
    address public FLORENTINES;

    uint64 public nextFlorinId = 1;
    uint64 public currentRound = 1;

    mapping(uint64 => uint64) public parentOf;
    mapping(uint64 => uint64) public roundOf;
    mapping(uint64 => mapping(uint64 => bool)) public florentineClaimedInRound;
    mapping(uint64 => uint64[]) florinsOfFlorentine;
    mapping(address => uint64[]) florinsOfOwner;
    mapping(uint64 => address) private _owners;
    mapping(address => uint64) private _balances;
    mapping(address => address) private _delegates;

    string public baseURI;
    @account(electionContractAccount)
    address public electionContract;
    uint64 public nominationBurnAmount;
    bool public electionActive;
    address public owner;
    address public pendingOwner;

    event RoundAdvanced(uint64 newRound);
    event BaseUriUpdated(string cid);
    event ElectionContractSet(address electionContract);
    event ElectionActiveSet(bool active);
    event FlorinMinted(uint64 florinId, uint64 florentineId, address recipient, uint64 round);
    event FlorinReunited(uint64 florinId, uint64 florentineId, address newOwner);
    event FlorinBurned(uint64 florinId, uint64 florentineId, address burner);
    event VoteBurnSkipped(uint64 florinId, address voter);
    event FlorinBurnedForVote(uint64 florinId, address voter);
    event BatchVoteBurn(address voter, uint64[] florinIds);
    event NominationBurn(address nominator, uint64 burnedCount);
    event SingleNominationBurn(address nominator, uint64 florinId);
    event NominationBurnAmountSet(uint64 newAmount);
    event BurnAllCompleted(uint64 start, uint64 end, uint64 burnedCount);
    event AirdropSkipped(address intendedRecipient, address currentOwner, uint64 florentineId, uint64 round);
    event AirdropDuplicate(address intendedRecipient, uint64 florentineId, uint64 round);
    event Transfer(address from, address to, uint64 tokenId);

    @payer(payer)
    @space(8192)
    constructor(@mutableSigner payer address florentinesAddress) {
        require(florentinesAddress != address(0));
        FLORENTINES = florentinesAddress;
        owner = tx.accounts.payer.key;
    }

    modifier onlyOwner() {
        require(tx.accounts.payer.key == owner);
        _;
    }

    @account(dataAccount)
    function advanceRound() external onlyOwner {
        currentRound += 1;
        emit RoundAdvanced(currentRound);
    }

    @account(dataAccount)
    function setBaseURI(string calldata cid) external onlyOwner {
        baseURI = cid;
        emit BaseUriUpdated(cid);
    }

    @account(dataAccount)
    function setElectionContract(address election) external onlyOwner {
        require(!electionActive);
        require(election != address(0));
        electionContract = election;
        emit ElectionContractSet(election);
    }

    @account(dataAccount)
    function setElectionActive(bool active) external onlyOwner {
        electionActive = active;
        emit ElectionActiveSet(active);
    }

    @account(dataAccount)
    function setNominationBurnAmount(uint64 amount) external onlyOwner {
        require(!electionActive);
        nominationBurnAmount = amount;
        emit NominationBurnAmountSet(amount);
    }

    @account(dataAccount)
    @account(electionContractAccount)
    function burnForVote(uint64[] calldata florinIds, address voter) external returns (uint64 burnedCount) {
        require(tx.accounts.payer.key == electionContract);

        uint64[] memory burned = new uint64[](florinIds.length);

        for (uint64 i = 0; i < florinIds.length; i++) {
            uint64 fid = florinIds[i];
            if (_owners[fid] != voter) {
                revert();
            }
            uint64 parentFId = parentOf[fid];

            address parentOwner = _parentOwnerOf(parentFId);
            if (parentOwner == address(0)) {
                emit VoteBurnSkipped(fid, voter);
                continue;
            }

            if (parentOwner != voter) {
                emit VoteBurnSkipped(fid, voter);
                continue;
            }

            _burn(fid);
            burned[burnedCount++] = fid;
            emit FlorinBurnedForVote(fid, voter);
        }

        uint64[] memory actualBurned = new uint64[](burnedCount);
        for (uint64 i = 0; i < burnedCount; i++) {
            actualBurned[i] = burned[i];
        }
        emit BatchVoteBurn(voter, actualBurned);

        return burnedCount;
    }

    @account(dataAccount)
    @account(electionContractAccount)
    function burnAllToNominate(address nominator) external {
        require(tx.accounts.payer.key == electionContract);

        uint64[] storage florinIds = florinsOfOwner[nominator];
        uint64 burnedCount = 0;

        while (florinIds.length > 0) {
            uint64 lenBefore = uint64(florinIds.length);
            uint64 fid = florinIds[lenBefore - 1];

            if (_owners[fid] == nominator) {
                _burn(fid);
                burnedCount++;
            } else {
                florinIds.pop();
            }

            if (uint64(florinIds.length) >= lenBefore) {
                revert();
            }
        }

        require(burnedCount > 0);
        emit NominationBurn(nominator, burnedCount);
    }

    @account(dataAccount)
    @account(electionContractAccount)
    function burnAllToNominateBounded(address nominator, uint64 maxBurns)
        external
        returns (bool complete, uint64 burnedCount)
    {
        require(tx.accounts.payer.key == electionContract);
        require(maxBurns > 0);

        uint64[] storage florinIds = florinsOfOwner[nominator];

        while (florinIds.length > 0 && burnedCount < maxBurns) {
            uint64 lenBefore = uint64(florinIds.length);
            uint64 fid = florinIds[lenBefore - 1];

            if (_owners[fid] == nominator) {
                _burn(fid);
                burnedCount++;
            } else {
                florinIds.pop();
            }

            if (uint64(florinIds.length) >= lenBefore) {
                revert();
            }
        }

        complete = (florinIds.length == 0);

        if (burnedCount > 0) {
            emit NominationBurn(nominator, burnedCount);
        }

        return (complete, burnedCount);
    }

    @account(dataAccount)
    @account(electionContractAccount)
    function burnOneToNominate(address nominator, uint64 florinId) external {
        require(tx.accounts.payer.key == electionContract);
        require(_owners[florinId] == nominator);

        _burn(florinId);
        emit SingleNominationBurn(nominator, florinId);
    }

    @account(dataAccount)
    @account(electionContractAccount)
    function burnAnyOneToNominate(address nominator) external {
        require(tx.accounts.payer.key == electionContract);

        uint64[] storage florinIds = florinsOfOwner[nominator];

        while (florinIds.length > 0) {
            uint64 lenBefore = uint64(florinIds.length);
            uint64 fid = florinIds[lenBefore - 1];

            if (_owners[fid] == nominator) {
                _burn(fid);
                emit SingleNominationBurn(nominator, fid);
                return;
            }

            florinIds.pop();

            if (uint64(florinIds.length) >= lenBefore) {
                revert();
            }
        }

        revert();
    }

    @account(dataAccount)
    @account(electionContractAccount)
    function burnManyToNominate(address nominator) external {
        require(tx.accounts.payer.key == electionContract);

        uint64 target = nominationBurnAmount;
        require(target > 0);

        uint64[] storage florinIds = florinsOfOwner[nominator];
        uint64 burnedCount = 0;

        while (florinIds.length > 0) {
            uint64 lenBefore = uint64(florinIds.length);
            uint64 fid = florinIds[lenBefore - 1];

            if (_owners[fid] == nominator) {
                _burn(fid);
                burnedCount++;

                if (burnedCount >= target) {
                    emit NominationBurn(nominator, burnedCount);
                    return;
                }
            } else {
                florinIds.pop();
            }

            if (uint64(florinIds.length) >= lenBefore) {
                revert();
            }
        }

        require(burnedCount >= target);
        emit NominationBurn(nominator, burnedCount);
    }

    @account(dataAccount)
    function airdrop(
        address[] calldata recipients,
        uint64[] calldata florentineIds
    ) external onlyOwner {
        require(recipients.length == florentineIds.length);

        uint64 round = currentRound;
        for (uint64 i = 0; i < recipients.length; i++) {
            uint64 fId = florentineIds[i];
            address intended = recipients[i];

            if (florentineClaimedInRound[fId][round]) {
                emit AirdropDuplicate(intended, fId, round);
                continue;
            }

            address currentOwnerAddr = _parentOwnerOf(fId);
            if (currentOwnerAddr == address(0)) {
                emit AirdropSkipped(intended, address(0), fId, round);
                continue;
            }
            if (currentOwnerAddr != intended) {
                emit AirdropSkipped(intended, currentOwnerAddr, fId, round);
                continue;
            }

            _mintFlorin(intended, fId, round);
        }
    }

    function _mintFlorin(
        address recipient,
        uint64 florentineId,
        uint64 round
    ) internal returns (bool minted) {
        uint64 florinId = nextFlorinId;

        _mint(recipient, florinId);
        nextFlorinId++;
        parentOf[florinId] = florentineId;
        roundOf[florinId] = round;
        florentineClaimedInRound[florentineId][round] = true;
        florinsOfFlorentine[florentineId].push(florinId);

        emit FlorinMinted(florinId, florentineId, recipient, round);
        return true;
    }

    function _mint(address to, uint64 tokenId) internal {
        require(to != address(0));
        require(_owners[tokenId] == address(0));
        _owners[tokenId] = to;
        _balances[to] += 1;
        emit Transfer(address(0), to, tokenId);

        if (_delegates[to] == address(0)) {
            _delegates[to] = to;
        }
    }

    @account(dataAccount)
    function reuniteIfOrphaned(uint64 florinId) external {
        _reuniteIfOrphaned(florinId);
    }

    @account(dataAccount)
    function reuniteIfOrphanedBatch(uint64[] calldata florinIds) external {
        for (uint64 i = 0; i < florinIds.length; i++) {
            uint64 florinId = florinIds[i];

            if (_owners[florinId] == address(0)) {
                continue;
            }

            _tryReunite(florinId);
        }
    }

    @account(dataAccount)
    function reuniteIfOrphanedByFlorentinePaginated(
        uint64 florentineId,
        uint64 offset,
        uint64 limit
    ) external {
        uint64[] storage children = florinsOfFlorentine[florentineId];
        if (children.length == 0) return;
        require(offset < children.length);

        uint64 end = limit == 0 ? uint64(children.length) : (offset + limit > uint64(children.length) ? uint64(children.length) : offset + limit);

        for (uint64 i = offset; i < end; i++) {
            _tryReunite(children[i]);
        }
    }

    @account(dataAccount)
    function reuniteIfOrphanedByFlorentine(uint64 florentineId) external {
        reuniteIfOrphanedByFlorentinePaginated(florentineId, 0, 0);
    }

    @account(dataAccount)
    function reuniteIfOrphanedRange(uint64 start, uint64 end) external {
        require(start > 0 && end > 0 && start <= end && end <= nextFlorinId - 1);

        for (uint64 florinId = start; florinId <= end; florinId++) {
            if (_owners[florinId] == address(0)) {
                continue;
            }

            _tryReunite(florinId);
        }
    }

    function _tryReunite(uint64 florinId) internal {
        if (_owners[florinId] == address(0)) return;

        uint64 parentFId = parentOf[florinId];
        address florinHolder = _owners[florinId];

        address parentOwnerAddr = _parentOwnerOf(parentFId);
        if (parentOwnerAddr == address(0)) {
            _burn(florinId);
            emit FlorinBurned(florinId, parentFId, address(0));
            return;
        }

        if (parentOwnerAddr != florinHolder) {
            _transfer(florinHolder, parentOwnerAddr, florinId);
            emit FlorinReunited(florinId, parentFId, parentOwnerAddr);
        }
    }

    function _reuniteIfOrphaned(uint64 florinId) internal {
        address florinHolder = _owners[florinId];
        require(florinHolder != address(0));
        uint64 parentFId = parentOf[florinId];

        address parentOwnerAddr = _parentOwnerOf(parentFId);
        if (parentOwnerAddr == address(0)) {
            _burn(florinId);
            emit FlorinBurned(florinId, parentFId, address(0));
            return;
        }

        require(parentOwnerAddr != florinHolder);

        _transfer(florinHolder, parentOwnerAddr, florinId);
        emit FlorinReunited(florinId, parentFId, parentOwnerAddr);
    }

    @account(dataAccount)
    function burn(uint64 florinId) external onlyOwner {
        _burn(florinId);
        emit FlorinBurned(florinId, parentOf[florinId], tx.accounts.payer.key);
    }

    @account(dataAccount)
    function burnAll(uint64 start, uint64 end) external onlyOwner {
        require(start > 0 && end > 0 && start <= end && end <= nextFlorinId - 1);

        uint64 burned = 0;
        for (uint64 fid = start; fid <= end; fid++) {
            if (_owners[fid] != address(0)) {
                _burn(fid);
                emit FlorinBurned(fid, parentOf[fid], tx.accounts.payer.key);
                burned++;
            }
        }
        emit BurnAllCompleted(start, end, burned);
    }

    function _burn(uint64 tokenId) internal {
        address tokenOwner = _owners[tokenId];
        require(tokenOwner != address(0));
        _balances[tokenOwner] -= 1;
        delete _owners[tokenId];
        _removeFromOwnerArray(tokenOwner, tokenId);
        emit Transfer(tokenOwner, address(0), tokenId);
    }

    function _transfer(address from, address to, uint64 tokenId) internal {
        require(_owners[tokenId] == from);
        require(to != address(0));
        _balances[from] -= 1;
        _balances[to] += 1;
        _owners[tokenId] = to;
        _removeFromOwnerArray(from, tokenId);
        florinsOfOwner[to].push(tokenId);

        if (_delegates[to] == address(0)) {
            _delegates[to] = to;
        }

        emit Transfer(from, to, tokenId);
    }

    function _removeFromOwnerArray(address tokenOwner, uint64 tokenId) internal {
        uint64[] storage arr = florinsOfOwner[tokenOwner];
        uint64 len = uint64(arr.length);
        if (len == 0) return;

        for (uint64 i = 0; i < len; i++) {
            if (arr[i] == tokenId) {
                arr[i] = arr[len - 1];
                arr.pop();
                return;
            }
        }
    }

    function _parentOwnerOf(uint64 tokenId) internal view returns (address) {
        return address(0);
    }

    function transferFrom(address, address, uint64) public pure {
        revert();
    }

    function safeTransferFrom(address, address, uint64, bytes memory) public pure {
        revert();
    }

    function approve(address, uint64) public pure {
        revert();
    }

    function setApprovalForAll(address, bool) public pure {
        revert();
    }

    @account(dataAccount)
    function locked(uint64 tokenId) external view returns (bool) {
        require(_owners[tokenId] != address(0));
        return true;
    }

    function supportsInterface(bytes4 id) public pure returns (bool) {
        return id == 0xb45a3c0e || id == 0x80ac58cd || id == 0x01ffc9a7;
    }

    @account(Clock)
    function clock() public view returns (uint64) {
        return block.timestamp;
    }

    function CLOCK_MODE() public pure returns (string memory) {
        return "mode=timestamp";
    }

    @account(dataAccount)
    function isOrphaned(uint64 florinId) public view returns (bool) {
        if (_owners[florinId] == address(0)) return false;
        uint64 parentFId = parentOf[florinId];
        address florinHolder = _owners[florinId];

        address parentOwnerAddr = _parentOwnerOf(parentFId);
        if (parentOwnerAddr == address(0)) return true;

        return parentOwnerAddr != florinHolder;
    }

    @account(dataAccount)
    function canBurnForVote(uint64 florinId, address voter)
        external
        view
        returns (bool burnable)
    {
        if (_owners[florinId] != voter) return false;
        if (isOrphaned(florinId)) return false;
        return true;
    }

    @account(dataAccount)
    function totalMinted() external view returns (uint64) {
        return nextFlorinId - 1;
    }

    @account(dataAccount)
    function ownerOf(uint64 tokenId) public view returns (address) {
        address tokenOwner = _owners[tokenId];
        require(tokenOwner != address(0));
        return tokenOwner;
    }

    @account(dataAccount)
    function balanceOf(address tokenOwner) public view returns (uint64) {
        require(tokenOwner != address(0));
        return _balances[tokenOwner];
    }

    @account(dataAccount)
    function delegates(address account) public view returns (address) {
        return _delegates[account];
    }

    @account(dataAccount)
    function getFlorinsOfFlorentine(uint64 florentineId) external view returns (uint64[] memory) {
        return florinsOfFlorentine[florentineId];
    }

    @account(dataAccount)
    function getFlorinsOfOwner(address tokenOwner) external view returns (uint64[] memory) {
        return florinsOfOwner[tokenOwner];
    }

    function _baseURI() internal view returns (string memory) {
        return baseURI;
    }

    @account(dataAccount)
    function tokenURI(uint64 tokenId) public view returns (string memory) {
        require(_owners[tokenId] != address(0));
        return baseURI;
    }
}