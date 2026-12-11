// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IERC721Minimal {
    function ownerOf(uint256 tokenId) external view returns (address owner);
}

@program_id("F1orinXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX")
contract Florin {
    address public FLORENTINES;
    uint256 public nextFlorinId = 1;
    uint256 public currentRound = 1;
    mapping(uint256 => uint256) public parentOf;
    mapping(uint256 => uint256) public roundOf;
    mapping(uint256 => mapping(uint256 => bool)) public florentineClaimedInRound;
    mapping(uint256 => uint256[]) florinsOfFlorentine;
    mapping(address => uint256[]) florinsOfOwner;
    string public baseURI;
    address public electionContract;
    uint128 public nominationBurnAmount;
    bool public electionActive;
    address private _owner;
    address private _pendingOwner;
    mapping(uint256 => address) private _owners;
    mapping(address => uint256) private _balances;
    mapping(uint256 => address) private _delegates;
    mapping(address => uint256) private _votingPower;

    event RoundAdvanced(uint256 indexed newRound);
    event BaseUriUpdated(string cid);
    event ElectionContractSet(address indexed electionContract);
    event ElectionActiveSet(bool active);
    event FlorinMinted(uint256 indexed florinId, uint256 indexed florentineId, address indexed recipient, uint256 round);
    event FlorinReunited(uint256 indexed florinId, uint256 indexed florentineId, address indexed newOwner);
    event FlorinBurned(uint256 indexed florinId, uint256 indexed florentineId, address indexed burner);
    event VoteBurnSkipped(uint256 indexed florinId, address indexed voter);
    event FlorinBurnedForVote(uint256 indexed florinId, address indexed voter);
    event BatchVoteBurn(address indexed voter, uint256[] florinIds);
    event NominationBurn(address indexed nominator, uint256 burnedCount);
    event SingleNominationBurn(address indexed nominator, uint256 indexed florinId);
    event NominationBurnAmountSet(uint256 newAmount);
    event BurnAllCompleted(uint256 indexed start, uint256 indexed end, uint256 burnedCount);
    event AirdropSkipped(address indexed intendedRecipient, address indexed currentOwner, uint256 indexed florentineId, uint256 round);
    event AirdropDuplicate(address indexed intendedRecipient, uint256 indexed florentineId, uint256 indexed round);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    event OwnershipTransferStarted(address indexed previousOwner, address indexed newOwner);
    event Transfer(address indexed from, address indexed to, uint256 indexed tokenId);
    event DelegateChanged(address indexed delegator, address indexed fromDelegate, address indexed toDelegate);
    event DelegateVotesChanged(address indexed delegate, uint256 previousBalance, uint256 newBalance);

    error Soulbound();
    error StillLinked();
    error LengthMismatch();
    error BadRange();
    error NotElectionContract();
    error NotVoterOwned();
    error NoFlorinsBurned();
    error NoProgress();
    error OnlyInternal();
    error ElectionIsActive();
    error ZeroAddress();
    error OwnableUnauthorizedAccount(address account);
    error OwnableInvalidOwner(address ownerAddr);
    error ERC721NonexistentToken(uint256 tokenId);
    error ERC721InvalidOwner(address ownerAddr);

    modifier onlyOwner() {
        if (tx.accounts[0].key != _owner) revert OwnableUnauthorizedAccount(tx.accounts[0].key);
        _;
    }

    constructor(@payer payer address florentinesAddress) {
        if (florentinesAddress == address(0)) revert ZeroAddress();
        FLORENTINES = florentinesAddress;
        _owner = tx.accounts[0].key;
        emit OwnershipTransferred(address(0), _owner);
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function pendingOwner() public view returns (address) {
        return _pendingOwner;
    }

    function transferOwnership(address newOwner) external onlyOwner {
        if (newOwner == address(0)) revert OwnableInvalidOwner(address(0));
        _pendingOwner = newOwner;
        emit OwnershipTransferStarted(_owner, newOwner);
    }

    function acceptOwnership() external {
        if (tx.accounts[0].key != _pendingOwner) revert OwnableUnauthorizedAccount(tx.accounts[0].key);
        address oldOwner = _owner;
        _owner = _pendingOwner;
        _pendingOwner = address(0);
        emit OwnershipTransferred(oldOwner, _owner);
    }

    function renounceOwnership() external onlyOwner {
        emit OwnershipTransferred(_owner, address(0));
        _owner = address(0);
    }

    function advanceRound() external onlyOwner {
        currentRound += 1;
        emit RoundAdvanced(currentRound);
    }

    function setBaseURI(string calldata cid) external onlyOwner {
        baseURI = cid;
        emit BaseUriUpdated(cid);
    }

    function setElectionContract(address election) external onlyOwner {
        if (electionActive) revert ElectionIsActive();
        if (election == address(0)) revert ZeroAddress();
        electionContract = election;
        emit ElectionContractSet(election);
    }

    function setElectionActive(bool active) external onlyOwner {
        electionActive = active;
        emit ElectionActiveSet(active);
    }

    function setNominationBurnAmount(uint128 amount) external onlyOwner {
        if (electionActive) revert ElectionIsActive();
        nominationBurnAmount = amount;
        emit NominationBurnAmountSet(amount);
    }

    function burnForVote(uint256[] calldata florinIds, address voter) external returns (uint256 burnedCount) {
        if (tx.accounts[0].key != electionContract) revert NotElectionContract();
        uint256[] memory burned = new uint256[](florinIds.length);
        for (uint256 i = 0; i < florinIds.length; ) {
            uint256 fid = florinIds[i];
            if (_owners[fid] != voter) revert NotVoterOwned();
            uint256 parentFId = parentOf[fid];
            (bool ok, address parentOwner) = _parentOwnerOf(parentFId);
            if (!ok) {
                emit VoteBurnSkipped(fid, voter);
                unchecked { i++; }
                continue;
            }
            if (parentOwner != voter) {
                emit VoteBurnSkipped(fid, voter);
                unchecked { i++; }
                continue;
            }
            _burn(fid);
            burned[burnedCount++] = fid;
            emit FlorinBurnedForVote(fid, voter);
            unchecked { i++; }
        }
        uint256[] memory trimmed = new uint256[](burnedCount);
        for (uint256 j = 0; j < burnedCount; j++) {
            trimmed[j] = burned[j];
        }
        emit BatchVoteBurn(voter, trimmed);
        return burnedCount;
    }

    function burnAllToNominate(address nominator) external {
        if (tx.accounts[0].key != electionContract) revert NotElectionContract();
        uint256[] storage florinIds = florinsOfOwner[nominator];
        uint256 burnedCount = 0;
        while (florinIds.length > 0) {
            uint256 lenBefore = florinIds.length;
            uint256 fid = florinIds[lenBefore - 1];
            if (_owners[fid] == nominator) {
                _burn(fid);
                unchecked { burnedCount++; }
            } else {
                florinIds.pop();
            }
            if (florinIds.length >= lenBefore) revert NoProgress();
        }
        if (burnedCount == 0) revert NoFlorinsBurned();
        emit NominationBurn(nominator, burnedCount);
    }

    function burnAllToNominateBounded(address nominator, uint256 maxBurns) external returns (bool complete, uint256 burnedCount) {
        if (tx.accounts[0].key != electionContract) revert NotElectionContract();
        if (maxBurns == 0) revert BadRange();
        uint256[] storage florinIds = florinsOfOwner[nominator];
        while (florinIds.length > 0 && burnedCount < maxBurns) {
            uint256 lenBefore = florinIds.length;
            uint256 fid = florinIds[lenBefore - 1];
            if (_owners[fid] == nominator) {
                _burn(fid);
                unchecked { burnedCount++; }
            } else {
                florinIds.pop();
            }
            if (florinIds.length >= lenBefore) revert NoProgress();
        }
        complete = (florinIds.length == 0);
        if (burnedCount > 0) {
            emit NominationBurn(nominator, burnedCount);
        }
        return (complete, burnedCount);
    }

    function burnOneToNominate(address nominator, uint256 florinId) external {
        if (tx.accounts[0].key != electionContract) revert NotElectionContract();
        if (_owners[florinId] != nominator) revert NotVoterOwned();
        _burn(florinId);
        emit SingleNominationBurn(nominator, florinId);
    }

    function burnAnyOneToNominate(address nominator) external {
        if (tx.accounts[0].key != electionContract) revert NotElectionContract();
        uint256[] storage florinIds = florinsOfOwner[nominator];
        while (florinIds.length > 0) {
            uint256 lenBefore = florinIds.length;
            uint256 fid = florinIds[lenBefore - 1];
            if (_owners[fid] == nominator) {
                _burn(fid);
                emit SingleNominationBurn(nominator, fid);
                return;
            }
            florinIds.pop();
            if (florinIds.length >= lenBefore) revert NoProgress();
        }
        revert NoFlorinsBurned();
    }

    function burnManyToNominate(address nominator) external {
        if (tx.accounts[0].key != electionContract) revert NotElectionContract();
        uint256 target = nominationBurnAmount;
        if (target == 0) revert NoFlorinsBurned();
        uint256[] storage florinIds = florinsOfOwner[nominator];
        uint256 burnedCount = 0;
        while (florinIds.length > 0) {
            uint256 lenBefore = florinIds.length;
            uint256 fid = florinIds[lenBefore - 1];
            if (_owners[fid] == nominator) {
                _burn(fid);
                unchecked { burnedCount++; }
                if (burnedCount >= target) {
                    emit NominationBurn(nominator, burnedCount);
                    return;
                }
            } else {
                florinIds.pop();
            }
            if (florinIds.length >= lenBefore) revert NoProgress();
        }
        if (burnedCount < target) revert NoFlorinsBurned();
        emit NominationBurn(nominator, burnedCount);
    }

    function airdrop(address[] calldata recipients, uint256[] calldata florentineIds) external onlyOwner {
        if (recipients.length != florentineIds.length) revert LengthMismatch();
        uint256 round = currentRound;
        for (uint256 i = 0; i < recipients.length; ) {
            uint256 fId = florentineIds[i];
            address intended = recipients[i];
            if (florentineClaimedInRound[fId][round]) {
                emit AirdropDuplicate(intended, fId, round);
                unchecked { i++; }
                continue;
            }
            (bool ok, address currentOwner) = _parentOwnerOf(fId);
            if (!ok) {
                emit AirdropSkipped(intended, address(0), fId, round);
                unchecked { i++; }
                continue;
            }
            if (currentOwner != intended) {
                emit AirdropSkipped(intended, currentOwner, fId, round);
                unchecked { i++; }
                continue;
            }
            _mintFlorin(intended, fId, round);
            unchecked { i++; }
        }
    }

    function _mintFlorin(address recipient, uint256 florentineId, uint256 round) internal returns (bool minted) {
        uint256 florinId = nextFlorinId;
        if (_owners[florinId] != address(0)) {
            emit AirdropSkipped(recipient, address(0), florentineId, round);
            return false;
        }
        _mint(recipient, florinId);
        nextFlorinId++;
        parentOf[florinId] = florentineId;
        roundOf[florinId] = round;
        florentineClaimedInRound[florentineId][round] = true;
        florinsOfFlorentine[florentineId].push(florinId);
        emit FlorinMinted(florinId, florentineId, recipient, round);
        return true;
    }

    function reuniteIfOrphaned(uint256 florinId) external {
        _reuniteIfOrphaned(florinId);
    }

    function reuniteIfOrphanedBatch(uint256[] calldata florinIds) external {
        for (uint256 i = 0; i < florinIds.length; ) {
            uint256 florinId = florinIds[i];
            if (_owners[florinId] == address(0)) {
                unchecked { i++; }
                continue;
            }
            _tryReunite(florinId);
            unchecked { i++; }
        }
    }

    function reuniteIfOrphanedByFlorentinePaginated(uint256 florentineId, uint256 offset, uint256 limit) external {
        uint256[] storage children = florinsOfFlorentine[florentineId];
        if (children.length == 0) return;
        if (offset >= children.length) revert BadRange();
        uint256 end = limit == 0 ? children.length : (offset + limit > children.length ? children.length : offset + limit);
        for (uint256 i = offset; i < end; ) {
            _tryReunite(children[i]);
            unchecked { i++; }
        }
    }

    function reuniteIfOrphanedByFlorentine(uint256 florentineId) external {
        this.reuniteIfOrphanedByFlorentinePaginated(florentineId, 0, 0);
    }

    function reuniteIfOrphanedRange(uint256 start, uint256 end) external {
        if (start == 0 || end == 0 || start > end || end > nextFlorinId - 1) revert BadRange();
        for (uint256 florinId = start; florinId <= end; ) {
            if (_owners[florinId] == address(0)) {
                unchecked { florinId++; }
                continue;
            }
            _tryReunite(florinId);
            unchecked { florinId++; }
        }
    }

    function _tryReunite(uint256 florinId) internal {
        if (_owners[florinId] == address(0)) return;
        uint256 parentFId = parentOf[florinId];
        address florinHolder = _owners[florinId];
        (bool ok, address parentOwner) = _parentOwnerOf(parentFId);
        if (!ok) {
            _burn(florinId);
            emit FlorinBurned(florinId, parentFId, address(0));
            return;
        }
        if (parentOwner != florinHolder) {
            _transfer(florinHolder, parentOwner, florinId);
            emit FlorinReunited(florinId, parentFId, parentOwner);
        }
    }

    function _reuniteIfOrphaned(uint256 florinId) internal {
        address florinHolder = _owners[florinId];
        if (florinHolder == address(0)) revert ERC721NonexistentToken(florinId);
        uint256 parentFId = parentOf[florinId];
        (bool ok, address parentOwner) = _parentOwnerOf(parentFId);
        if (!ok) {
            _burn(florinId);
            emit FlorinBurned(florinId, parentFId, address(0));
            return;
        }
        if (parentOwner == florinHolder) revert StillLinked();
        _transfer(florinHolder, parentOwner, florinId);
        emit FlorinReunited(florinId, parentFId, parentOwner);
    }

    function burn(uint256 florinId) external onlyOwner {
        _burn(florinId);
        emit FlorinBurned(florinId, parentOf[florinId], tx.accounts[0].key);
    }

    function burnAll(uint256 start, uint256 end) external onlyOwner {
        if (start == 0 || end == 0 || start > end || end > nextFlorinId - 1) revert BadRange();
        uint256 burned = 0;
        for (uint256 fid = start; fid <= end; ) {
            if (_owners[fid] != address(0)) {
                _burn(fid);
                emit FlorinBurned(fid, parentOf[fid], tx.accounts[0].key);
                unchecked { burned++; }
            }
            unchecked { fid++; }
        }
        emit BurnAllCompleted(start, end, burned);
    }

    function _update(address to, uint256 tokenId, address auth) internal returns (address) {
        address from = _owners[tokenId];
        if (auth != address(0) && auth != from) revert Soulbound();
        if (from != address(0)) {
            _removeFromOwnerArray(from, tokenId);
            unchecked { _balances[from] -= 1; }
            address del = _delegates[from];
            if (del != address(0)) {
                uint256 prev = _votingPower[del];
                _votingPower[del] = prev - 1;
                emit DelegateVotesChanged(del, prev, prev - 1);
            }
        }
        if (to != address(0)) {
            florinsOfOwner[to].push(tokenId);
            unchecked { _balances[to] += 1; }
            address del = _delegates[to];
            if (del != address(0)) {
                uint256 prev = _votingPower[del];
                _votingPower[del] = prev + 1;
                emit DelegateVotesChanged(del, prev, prev + 1);
            }
        }
        _owners[tokenId] = to;
        if (to != address(0) && _delegates[to] == address(0)) {
            _delegate(to, to);
        }
        emit Transfer(from, to, tokenId);
        return from;
    }

    function _mint(address to, uint256 tokenId) internal {
        if (to == address(0)) revert ERC721InvalidOwner(address(0));
        if (_owners[tokenId] != address(0)) revert ERC721InvalidOwner(to);
        _update(to, tokenId, address(0));
    }

    function _burn(uint256 tokenId) internal {
        address ownerAddr = _owners[tokenId];
        if (ownerAddr == address(0)) revert ERC721NonexistentToken(tokenId);
        _update(address(0), tokenId, address(0));
    }

    function _transfer(address from, address to, uint256 tokenId) internal {
        if (_owners[tokenId] != from) revert ERC721InvalidOwner(from);
        if (to == address(0)) revert ERC721InvalidOwner(address(0));
        _update(to, tokenId, from);
    }

    function _removeFromOwnerArray(address ownerAddr, uint256 tokenId) internal {
        uint256[] storage arr = florinsOfOwner[ownerAddr];
        uint256 len = arr.length;
        if (len == 0) return;
        for (uint256 i = 0; i < len; ) {
            if (arr[i] == tokenId) {
                uint256 lastIdx = len - 1;
                arr[i] = arr[lastIdx];
                arr.pop();
                return;
            }
            unchecked { i++; }
        }
    }

    function _delegate(address delegator, address delegatee) internal {
        address oldDelegate = _delegates[delegator];
        _delegates[delegator] = delegatee;
        uint256 bal = _balances[delegator];
        if (oldDelegate != address(0) && bal > 0) {
            uint256 prev = _votingPower[oldDelegate];
            _votingPower[oldDelegate] = prev - bal;
            emit DelegateVotesChanged(oldDelegate, prev, prev - bal);
        }
        if (delegatee != address(0) && bal > 0) {
            uint256 prev = _votingPower[delegatee];
            _votingPower[delegatee] = prev + bal;
            emit DelegateVotesChanged(delegatee, prev, prev + bal);
        }
        emit DelegateChanged(delegator, oldDelegate, delegatee);
    }

    function delegate(address delegatee) external {
        _delegate(tx.accounts[0].key, delegatee);
    }

    function delegates(address account) public view returns (address) {
        return _delegates[account];
    }

    function getVotes(address account) public view returns (uint256) {
        return _votingPower[account];
    }

    function getPastVotes(address account, uint256) public view returns (uint256) {
        return _votingPower[account];
    }

    function getPastTotalSupply(uint256) public view returns (uint256) {
        return nextFlorinId - 1;
    }

    function _parentOwnerOf(uint256 tokenId) internal view returns (bool success, address tokenOwner) {
        try IERC721Minimal(FLORENTINES).ownerOf(tokenId) returns (address o) {
            return (true, o);
        } catch {
            return (false, address(0));
        }
    }

    function transferFrom(address, address, uint256) public pure {
        revert Soulbound();
    }

    function safeTransferFrom(address, address, uint256, bytes memory) public pure {
        revert Soulbound();
    }

    function approve(address, uint256) public pure {
        revert Soulbound();
    }

    function setApprovalForAll(address, bool) public pure {
        revert Soulbound();
    }

    function locked(uint256 tokenId) external view returns (bool) {
        if (_owners[tokenId] == address(0)) revert ERC721NonexistentToken(tokenId);
        return true;
    }

    function supportsInterface(bytes4 id) public pure returns (bool) {
        return id == 0xb45a3c0e || id == 0x80ac58cd || id == 0x01ffc9a7;
    }

    function clock() public view returns (uint48) {
        return uint48(block.timestamp);
    }

    function CLOCK_MODE() public pure returns (string memory) {
        return "mode=timestamp";
    }

    function isOrphaned(uint256 florinId) public view returns (bool) {
        if (_owners[florinId] == address(0)) return false;
        uint256 parentFId = parentOf[florinId];
        address florinHolder = _owners[florinId];
        (bool ok, address parentOwner) = _parentOwnerOf(parentFId);
        if (!ok) return true;
        return parentOwner != florinHolder;
    }

    function canBurnForVote(uint256 florinId, address voter) external view returns (bool burnable) {
        if (_owners[florinId] != voter) return false;
        if (isOrphaned(florinId)) return false;
        return true;
    }

    function totalMinted() external view returns (uint256) {
        return nextFlorinId - 1;
    }

    function _baseURI() internal view returns (string memory) {
        return baseURI;
    }

    function tokenURI(uint256 tokenId) external view returns (string memory) {
        if (_owners[tokenId] == address(0)) revert ERC721NonexistentToken(tokenId);
        string memory base = _baseURI();
        if (bytes(base).length == 0) return "";
        return string(abi.encodePacked(base, _toString(tokenId)));
    }

    function balanceOf(address ownerAddr) external view returns (uint256) {
        if (ownerAddr == address(0)) revert ERC721InvalidOwner(address(0));
        return _balances[ownerAddr];
    }

    function ownerOf(uint256 tokenId) public view returns (address) {
        address ownerAddr = _owners[tokenId];
        if (ownerAddr == address(0)) revert ERC721NonexistentToken(tokenId);
        return ownerAddr;
    }

    function name() public pure returns (string memory) {
        return "The Florins";
    }

    function symbol() public pure returns (string memory) {
        return "FLRN";
    }

    function getFlorinsOfFlorentine(uint256 florentineId) external view returns (uint256[] memory) {
        return florinsOfFlorentine[florentineId];
    }

    function getFlorinsOfOwner(address ownerAddr) external view returns (uint256[] memory) {
        return florinsOfOwner[ownerAddr];
    }

    function _toString(uint256 value) internal pure returns (string memory) {
        if (value == 0) return "0";
        uint256 temp = value;
        uint256 digits;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(digits);
        while (value != 0) {
            digits -= 1;
            buffer[digits] = bytes1(uint8(48 + uint256(value % 10)));
            value /= 10;
        }
        return string(buffer);
    }
}