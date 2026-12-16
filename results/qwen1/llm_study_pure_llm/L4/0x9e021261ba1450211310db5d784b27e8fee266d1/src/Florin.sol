// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IERC721 {
    function ownerOf(uint256 tokenId) external view returns (address);
}

contract Florin {
    IERC721 public immutable FLORENTINES;

    uint256 public nextFlorinId = 1;
    uint256 public currentRound = 1;

    mapping(uint256 => uint256) public parentOf;
    mapping(uint256 => uint256) public roundOf;
    mapping(uint256 => mapping(uint256 => bool)) public florentineClaimedInRound;
    mapping(uint256 => uint256[]) florinsOfFlorentine;
    mapping(address => uint256[]) florinsOfOwner;

    mapping(uint256 => address) private _owners;
    mapping(address => uint256) private _balances;
    mapping(address => address) private _delegates;
    mapping(address => uint256) private _votingPower;

    string public baseURI;
    address public electionContract;
    uint128 public nominationBurnAmount;
    bool public electionActive;
    address private _owner;
    address private _pendingOwner;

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
    event Transfer(address indexed from, address indexed to, uint256 indexed tokenId);
    event DelegateChanged(address indexed delegator, address indexed fromDelegate, address indexed toDelegate);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    event OwnershipTransferStarted(address indexed previousOwner, address indexed newOwner);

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
    error ERC721NonexistentToken(uint256 tokenId);
    error ERC721InvalidSender(address sender);
    error ERC721InvalidReceiver(address receiver);

    modifier onlyOwner() {
        if (msg.sender != _owner) revert OwnableUnauthorizedAccount(msg.sender);
        _;
    }

    constructor(address florentinesAddress) {
        if (florentinesAddress == address(0)) revert ZeroAddress();
        FLORENTINES = IERC721(florentinesAddress);
        _owner = msg.sender;
        emit OwnershipTransferred(address(0), msg.sender);
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function transferOwnership(address newOwner) external onlyOwner {
        if (newOwner == address(0)) revert ZeroAddress();
        _pendingOwner = newOwner;
        emit OwnershipTransferStarted(_owner, newOwner);
    }

    function acceptOwnership() external {
        if (msg.sender != _pendingOwner) revert OwnableUnauthorizedAccount(msg.sender);
        address oldOwner = _owner;
        _owner = _pendingOwner;
        _pendingOwner = address(0);
        emit OwnershipTransferred(oldOwner, _owner);
    }

    function pendingOwner() external view returns (address) {
        return _pendingOwner;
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
        if (msg.sender != electionContract) revert NotElectionContract();

        uint256[] memory burned = new uint256[](florinIds.length);

        for (uint256 i = 0; i < florinIds.length; i++) {
            uint256 fid = florinIds[i];
            if (ownerOf(fid) != voter) revert NotVoterOwned();
            uint256 parentFId = parentOf[fid];

            (bool ok, address parentOwnerAddr) = _parentOwnerOf(parentFId);
            if (!ok) {
                emit VoteBurnSkipped(fid, voter);
                continue;
            }

            if (parentOwnerAddr != voter) {
                emit VoteBurnSkipped(fid, voter);
                continue;
            }

            _burn(fid);
            burned[burnedCount] = fid;
            burnedCount++;
            emit FlorinBurnedForVote(fid, voter);
        }

        uint256[] memory actualBurned = new uint256[](burnedCount);
        for (uint256 i = 0; i < burnedCount; i++) {
            actualBurned[i] = burned[i];
        }
        emit BatchVoteBurn(voter, actualBurned);

        return burnedCount;
    }

    function burnAllToNominate(address nominator) external {
        if (msg.sender != electionContract) revert NotElectionContract();

        uint256[] storage fids = florinsOfOwner[nominator];
        uint256 burnedCount = 0;

        while (fids.length > 0) {
            uint256 lenBefore = fids.length;
            uint256 fid = fids[lenBefore - 1];

            if (ownerOf(fid) == nominator) {
                _burn(fid);
                burnedCount++;
            } else {
                fids.pop();
            }

            if (fids.length >= lenBefore) revert NoProgress();
        }

        if (burnedCount == 0) revert NoFlorinsBurned();
        emit NominationBurn(nominator, burnedCount);
    }

    function burnAllToNominateBounded(address nominator, uint256 maxBurns)
        external
        returns (bool complete, uint256 burnedCount)
    {
        if (msg.sender != electionContract) revert NotElectionContract();
        if (maxBurns == 0) revert BadRange();

        uint256[] storage fids = florinsOfOwner[nominator];

        while (fids.length > 0 && burnedCount < maxBurns) {
            uint256 lenBefore = fids.length;
            uint256 fid = fids[lenBefore - 1];

            if (ownerOf(fid) == nominator) {
                _burn(fid);
                burnedCount++;
            } else {
                fids.pop();
            }

            if (fids.length >= lenBefore) revert NoProgress();
        }

        complete = (fids.length == 0);

        if (burnedCount > 0) {
            emit NominationBurn(nominator, burnedCount);
        }

        return (complete, burnedCount);
    }

    function burnOneToNominate(address nominator, uint256 florinId) external {
        if (msg.sender != electionContract) revert NotElectionContract();
        if (ownerOf(florinId) != nominator) revert NotVoterOwned();

        _burn(florinId);
        emit SingleNominationBurn(nominator, florinId);
    }

    function burnAnyOneToNominate(address nominator) external {
        if (msg.sender != electionContract) revert NotElectionContract();

        uint256[] storage fids = florinsOfOwner[nominator];

        while (fids.length > 0) {
            uint256 lenBefore = fids.length;
            uint256 fid = fids[lenBefore - 1];

            if (ownerOf(fid) == nominator) {
                _burn(fid);
                emit SingleNominationBurn(nominator, fid);
                return;
            }

            fids.pop();

            if (fids.length >= lenBefore) revert NoProgress();
        }

        revert NoFlorinsBurned();
    }

    function burnManyToNominate(address nominator) external {
        if (msg.sender != electionContract) revert NotElectionContract();

        uint256 target = nominationBurnAmount;
        if (target == 0) revert NoFlorinsBurned();

        uint256[] storage fids = florinsOfOwner[nominator];
        uint256 burnedCount = 0;

        while (fids.length > 0) {
            uint256 lenBefore = fids.length;
            uint256 fid = fids[lenBefore - 1];

            if (ownerOf(fid) == nominator) {
                _burn(fid);
                burnedCount++;

                if (burnedCount >= target) {
                    emit NominationBurn(nominator, burnedCount);
                    return;
                }
            } else {
                fids.pop();
            }

            if (fids.length >= lenBefore) revert NoProgress();
        }

        if (burnedCount < target) revert NoFlorinsBurned();
        emit NominationBurn(nominator, burnedCount);
    }

    function airdrop(
        address[] calldata recipients,
        uint256[] calldata florentineIds
    ) external onlyOwner {
        if (recipients.length != florentineIds.length) revert LengthMismatch();

        uint256 round = currentRound;
        for (uint256 i = 0; i < recipients.length; i++) {
            uint256 fId = florentineIds[i];
            address intended = recipients[i];

            if (florentineClaimedInRound[fId][round]) {
                emit AirdropDuplicate(intended, fId, round);
                continue;
            }

            (bool ok, address currentOwnerAddr) = _parentOwnerOf(fId);
            if (!ok) {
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
        uint256 florentineId,
        uint256 round
    ) internal returns (bool minted) {
        uint256 florinId = nextFlorinId;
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
        for (uint256 i = 0; i < florinIds.length; i++) {
            uint256 florinId = florinIds[i];

            if (_ownerOf(florinId) == address(0)) {
                continue;
            }

            _tryReunite(florinId);
        }
    }

    function reuniteIfOrphanedByFlorentinePaginated(
        uint256 florentineId,
        uint256 offset,
        uint256 limit
    ) external {
        uint256[] storage children = florinsOfFlorentine[florentineId];
        if (children.length == 0) return;
        if (offset >= children.length) revert BadRange();

        uint256 end = limit == 0 ? children.length : (offset + limit > children.length ? children.length : offset + limit);

        for (uint256 i = offset; i < end; i++) {
            _tryReunite(children[i]);
        }
    }

    function reuniteIfOrphanedByFlorentine(uint256 florentineId) external {
        this.reuniteIfOrphanedByFlorentinePaginated(florentineId, 0, 0);
    }

    function reuniteIfOrphanedRange(uint256 start, uint256 end) external {
        if (start == 0 || end == 0 || start > end || end > nextFlorinId - 1)
            revert BadRange();

        for (uint256 florinId = start; florinId <= end; florinId++) {
            if (_ownerOf(florinId) == address(0)) {
                continue;
            }

            _tryReunite(florinId);
        }
    }

    function _tryReunite(uint256 florinId) internal {
        if (_ownerOf(florinId) == address(0)) return;

        uint256 parentFId = parentOf[florinId];
        address florinHolder = ownerOf(florinId);

        (bool ok, address parentOwnerAddr) = _parentOwnerOf(parentFId);
        if (!ok) {
            _burn(florinId);
            emit FlorinBurned(florinId, parentFId, address(0));
            return;
        }

        if (parentOwnerAddr != florinHolder) {
            _transfer(florinHolder, parentOwnerAddr, florinId);
            emit FlorinReunited(florinId, parentFId, parentOwnerAddr);
        }
    }

    function _reuniteIfOrphaned(uint256 florinId) internal {
        address florinHolder = ownerOf(florinId);
        uint256 parentFId = parentOf[florinId];

        (bool ok, address parentOwnerAddr) = _parentOwnerOf(parentFId);
        if (!ok) {
            _burn(florinId);
            emit FlorinBurned(florinId, parentFId, address(0));
            return;
        }

        if (parentOwnerAddr == florinHolder) revert StillLinked();

        _transfer(florinHolder, parentOwnerAddr, florinId);
        emit FlorinReunited(florinId, parentFId, parentOwnerAddr);
    }

    function burn(uint256 florinId) external onlyOwner {
        _burn(florinId);
        emit FlorinBurned(florinId, parentOf[florinId], msg.sender);
    }

    function burnAll(uint256 start, uint256 end) external onlyOwner {
        if (start == 0 || end == 0 || start > end || end > nextFlorinId - 1)
            revert BadRange();

        uint256 burned = 0;
        for (uint256 fid = start; fid <= end; fid++) {
            if (_ownerOf(fid) != address(0)) {
                _burn(fid);
                emit FlorinBurned(fid, parentOf[fid], msg.sender);
                burned++;
            }
        }
        emit BurnAllCompleted(start, end, burned);
    }

    function _update(address to, uint256 tokenId, address auth)
        internal
        returns (address)
    {
        address from = _ownerOf(tokenId);

        if (auth != address(0) && auth != from) {
            revert Soulbound();
        }

        if (from != address(0)) {
            _removeFromOwnerArray(from, tokenId);
            _balances[from] -= 1;
            _moveDelegates(delegates(from), address(0), 1);
            delete _owners[tokenId];
        }

        if (to != address(0)) {
            _owners[tokenId] = to;
            _balances[to] += 1;
            florinsOfOwner[to].push(tokenId);
            _moveDelegates(address(0), delegates(to), 1);
        }

        if (to != address(0) && delegates(to) == address(0)) {
            _delegate(to, to);
        }

        emit Transfer(from, to, tokenId);
        return from;
    }

    function _mint(address to, uint256 tokenId) internal {
        if (to == address(0)) revert ERC721InvalidReceiver(address(0));
        if (_owners[tokenId] != address(0)) revert("ERC721: token already minted");
        _update(to, tokenId, address(0));
    }

    function _burn(uint256 tokenId) internal {
        address currentOwner = ownerOf(tokenId);
        _update(address(0), tokenId, address(0));
    }

    function _transfer(address from, address to, uint256 tokenId) internal {
        if (from == address(0)) revert ERC721InvalidSender(address(0));
        if (to == address(0)) revert ERC721InvalidReceiver(address(0));
        if (ownerOf(tokenId) != from) revert("ERC721: wrong owner");
        _update(to, tokenId, address(0));
    }

    function _removeFromOwnerArray(address ownerAddr, uint256 tokenId) internal {
        uint256[] storage arr = florinsOfOwner[ownerAddr];
        uint256 len = arr.length;
        if (len == 0) return;

        for (uint256 i = 0; i < len; i++) {
            if (arr[i] == tokenId) {
                uint256 lastIdx = len - 1;
                arr[i] = arr[lastIdx];
                arr.pop();
                return;
            }
        }
    }

    function _parentOwnerOf(uint256 tokenId)
        internal
        view
        returns (bool success, address tokenOwner)
    {
        try FLORENTINES.ownerOf(tokenId) returns (address addr) {
            return (true, addr);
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
        ownerOf(tokenId);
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
        if (_ownerOf(florinId) == address(0)) return false;
        uint256 parentFId = parentOf[florinId];
        address florinHolder = ownerOf(florinId);

        (bool ok, address parentOwnerAddr) = _parentOwnerOf(parentFId);
        if (!ok) return true;

        return parentOwnerAddr != florinHolder;
    }

    function canBurnForVote(uint256 florinId, address voter)
        external
        view
        returns (bool burnable)
    {
        if (ownerOf(florinId) != voter) return false;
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
        if (_ownerOf(tokenId) == address(0)) revert ERC721NonexistentToken(tokenId);
        string memory base = _baseURI();
        return string(abi.encodePacked(base, _toString(tokenId)));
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

    function ownerOf(uint256 tokenId) public view returns (address) {
        address tokenOwner = _ownerOf(tokenId);
        if (tokenOwner == address(0)) revert ERC721NonexistentToken(tokenId);
        return tokenOwner;
    }

    function _ownerOf(uint256 tokenId) internal view returns (address) {
        return _owners[tokenId];
    }

    function balanceOf(address ownerAddr) external view returns (uint256) {
        if (ownerAddr == address(0)) revert ERC721InvalidReceiver(address(0));
        return _balances[ownerAddr];
    }

    function getFlorinsOfFlorentine(uint256 florentineId) external view returns (uint256[] memory) {
        return florinsOfFlorentine[florentineId];
    }

    function getFlorinsOfOwner(address ownerAddr) external view returns (uint256[] memory) {
        return florinsOfOwner[ownerAddr];
    }

    function delegates(address account) public view returns (address) {
        return _delegates[account];
    }

    function delegate(address delegatee) external {
        _delegate(msg.sender, delegatee);
    }

    function _delegate(address delegator, address delegatee) internal {
        address currentDelegate = _delegates[delegator];
        uint256 delegatorBalance = _balances[delegator];
        _delegates[delegator] = delegatee;
        emit DelegateChanged(delegator, currentDelegate, delegatee);
        _moveDelegates(currentDelegate, delegatee, delegatorBalance);
    }

    function _moveDelegates(address src, address dst, uint256 amount) internal {
        if (src != dst && amount > 0) {
            if (src != address(0)) {
                _votingPower[src] -= amount;
            }
            if (dst != address(0)) {
                _votingPower[dst] += amount;
            }
        }
    }

    function getVotes(address account) external view returns (uint256) {
        return _votingPower[account];
    }

    function getPastVotes(address account, uint256) external view returns (uint256) {
        return _votingPower[account];
    }

    function getPastTotalSupply(uint256) external view returns (uint256) {
        return nextFlorinId - 1;
    }
}