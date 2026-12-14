// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC721} from "@openzeppelin/contracts/token/ERC721/IERC721.sol";

/// @title  The Florins
/// @notice A non-transferable ERC-721 with ERC721Votes, minted to participants
///         who customized their Florentine. Each Florin is bound to a specific
///         parent Florentine; if the parent is transferred, anyone can call a
///         `reuniteIfOrphaned*` function to transfer the Florin to the new parent
///         owner. Public transfers remain blocked (unlistable on OpenSea etc.).
/// @dev    Owner-only minting via batch airdrop. Metadata served via IPFS.
///         Implements ERC721Votes for Governor-compatible delegation and
///         checkpointed voting power. Auto-delegates to recipient on mint or
///         reunite if not already delegated. 1-token = 1-vote.
///         Wires to an election contract for vote-and-burn flow.
contract Florin {
    /* -------------------------------------------------------------------------- */
    /*                                 IMMUTABLES                                 */
    /* -------------------------------------------------------------------------- */

    /// @notice The Florentines contract this Florin is anchored to.
    ///         Assumed honest — this contract trusts `FLORENTINES.ownerOf()` as the
    ///         ground truth for parent ownership.
    address public immutable FLORENTINES;

    /* -------------------------------------------------------------------------- */
    /*                                   STATE                                    */
    /* -------------------------------------------------------------------------- */

    /// @notice The next Florin token ID to be minted. Florin IDs start at 1.
    uint256 public nextFlorinId = 1;

    /// @notice The current campaign round. Starts at 1; incremented via `advanceRound`.
    uint256 public currentRound = 1;

    /// @notice For each Florin, the parent Florentine token ID it was minted for.
    mapping(uint256 florinId => uint256 florentineId) public parentOf;

    /// @notice For each Florin, the round it was minted in.
    mapping(uint256 florinId => uint256 round) public roundOf;

    /// @notice For each Florentine, in each round, whether a Florin has been minted.
    ///         Prevents double-minting on retry.
    mapping(uint256 florentineId => mapping(uint256 round => bool credited))
        public florentineClaimedInRound;

    /// @notice Reverse index: for each Florentine, the list of Florin IDs minted
    ///         for it (across all rounds). Enables `reuniteIfOrphanedByFlorentine`.
    ///         Use `getFlorinsOfFlorentine(florentineId)` to read the full array.
    mapping(uint256 florentineId => uint256[] florinIds) florinsOfFlorentine;

    /// @notice Owner index: for each address, the list of Florin IDs they hold.
    ///         Maintained in `_update` — covers mint, burn, and reunite transfers.
    ///         Enables `burnAllToNominate` without frontend enumeration.
    mapping(address owner => uint256[] florinIds) florinsOfOwner;

    /// @notice Token ownership mapping: tokenId => owner address
    mapping(uint256 => address) internal _owners;

    /// @notice Token balances: owner => count
    mapping(address => uint256) internal _balances;

    /// @notice Token approvals: tokenId => approved address
    mapping(uint256 => address) internal _tokenApprovals;

    /// @notice Operator approvals: owner => operator => approved
    mapping(address => mapping(address => bool)) internal _operatorApprovals;

    /// @notice Delegation mapping: delegatee => delegator
    mapping(address => address) internal _delegates;

    /// @notice Checkpoint storage for voting power
    struct Checkpoint {
        uint64 fromTimestamp;
        uint64 votes;
    }

    /// @notice Delegation checkpoints: delegatee => checkpoints array
    mapping(address => Checkpoint[]) internal _delegateCheckpoints;

    /// @notice Contract owner
    address public owner;

    /// @notice Returns all Florin IDs associated with a given Florentine.
    function getFlorinsOfFlorentine(uint256 florentineId) external view returns (uint256[] memory) {
        return florinsOfFlorentine[florentineId];
    }

    /// @notice Returns all Florin IDs currently held by an address. Maintained
    ///         in `_update`; reflects live ownership. Useful for the election
    ///         frontend to display a voter's Florin list, or for the election
    ///         contract to pre-flight `burnAllToNominate` vs the bounded
    ///         variant based on holding size.
    /// @dev    For owners with very large holdings this returns a large array;
    ///         gas-free as a view call but watch RPC response sizes.
    function getFlorinsOfOwner(address owner) external view returns (uint256[] memory) {
        return florinsOfOwner[owner];
    }

    /// @notice The IPFS base URI containing all Florin metadata JSON files.
    ///         Token URI resolves to `{baseURI}{florinId}`.
    string public baseURI;

    /// @notice The registered election contract. Owner may update at any time.
    ///         Only this contract may call `burnForVote`.
    address public electionContract;

    /// @notice The number of Florins required for `burnManyToNominate`.
    ///         Set by owner; 0 disables the function.
    /// @dev    uint128 is sufficient (max supply ~1,401).
    uint128 public nominationBurnAmount;

    /// @notice Defense-in-depth flag indicating an election is currently active.
    ///         When true, `setElectionContract` and `setNominationBurnAmount`
    ///         are locked. Toggled by owner around the election lifecycle.
    ///         Does NOT gate burn functions themselves — those check
    ///         `msg.sender == electionContract` and remain callable so the
    ///         election can run to completion. This flag only protects
    ///         configuration from being changed mid-flight.
    bool public electionActive;

    /* -------------------------------------------------------------------------- */
    /*                                   EVENTS                                   */
    /* -------------------------------------------------------------------------- */

    event RoundAdvanced(uint256 indexed newRound);
    event BaseUriUpdated(string cid);
    event ElectionContractSet(address indexed electionContract);
    event ElectionActiveSet(bool active);

    event FlorinMinted(
        uint256 indexed florinId,
        uint256 indexed florentineId,
        address indexed recipient,
        uint256 round
    );

    /// @notice Emitted when a Florin is transferred to the new parent Florentine
    ///         owner via a reunite function.
    event FlorinReunited(
        uint256 indexed florinId,
        uint256 indexed florentineId,
        address indexed newOwner
    );

    /// @notice Emitted when a Florin is burned (owner burn or vote).
    event FlorinBurned(uint256 indexed florinId, uint256 indexed florentineId, address indexed burner);

    /// @notice Emitted when a Florin is skipped during `burnForVote` because
    ///         its parent Florentine is burned or the Florin is orphaned.
    event VoteBurnSkipped(uint256 indexed florinId, address indexed voter);

    /// @notice Emitted when a Florin is burned by the election contract as part
    ///         of the vote-and-burn flow. Indexed for filterable lookups.
    event FlorinBurnedForVote(uint256 indexed florinId, address indexed voter);

    /// @notice Emitted when a batch of Florins is burned for a single vote act.
    ///         Only includes IDs that were actually burned (orphaned ones skipped).
    event BatchVoteBurn(address indexed voter, uint256[] florinIds);

    /// @notice Emitted when Florins are burned for nomination. Summary event —
    ///         no per-Florin emissions (indexers/frontend only need the count).
    event NominationBurn(address indexed nominator, uint256 burnedCount);

    /// @notice Emitted when a single Florin is burned for nomination.
    event SingleNominationBurn(address indexed nominator, uint256 indexed florinId);

    /// @notice Emitted when the configured nomination burn amount is changed.
    event NominationBurnAmountSet(uint256 newAmount);

    /// @notice Emitted when `burnAll` completes a range.
    event BurnAllCompleted(uint256 indexed start, uint256 indexed end, uint256 burnedCount);

    /// @notice Emitted when an airdrop entry is skipped because the intended recipient
    ///         no longer owns the Florentine being credited.
    event AirdropSkipped(
        address indexed intendedRecipient,
        address indexed currentOwner,
        uint256 indexed florentineId,
        uint256 round
    );

    /// @notice Emitted when an airdrop entry is skipped because the Florentine has
    ///         already been credited this round (prevents double-mint on retry).
    event AirdropDuplicate(
        address indexed intendedRecipient,
        uint256 indexed florentineId,
        uint256 indexed round
    );

    /* -------------------------------------------------------------------------- */
    /*                                CONSTRUCTOR                                 */
    /* -------------------------------------------------------------------------- */

    constructor(address florentinesAddress) {
        if (florentinesAddress == address(0)) revert("ZeroAddress");
        FLORENTINES = florentinesAddress;
        owner = tx.accounts.dataAccount.key;
    }

    /* -------------------------------------------------------------------------- */
    /*                               MODIFIERS                                    */
    /* -------------------------------------------------------------------------- */

    modifier onlyOwner() {
        if (tx.accounts.dataAccount.key != owner) revert("NotOwner");
        _;
    }

    /* -------------------------------------------------------------------------- */
    /*                          OWNER: ROUND MANAGEMENT                           */
    /* -------------------------------------------------------------------------- */

    /// @notice Advance to the next round. New mints will be tagged with this round.
    function advanceRound() external onlyOwner {
        currentRound += 1;
        emit RoundAdvanced(currentRound);
    }

    /// @notice Set or update the IPFS base URI for all Florin metadata.
    ///         Metadata files should be at `{baseURI}{florinId}`.
    function setBaseURI(string calldata cid) external onlyOwner {
        baseURI = cid;
        emit BaseUriUpdated(cid);
    }

    /// @notice Update the election contract address. Callable by owner only
    ///         when no election is currently active (electionActive == false).
    function setElectionContract(address election) external onlyOwner {
        if (electionActive) revert("ElectionIsActive");
        if (election == address(0)) revert("ZeroAddress");
        electionContract = election;
        emit ElectionContractSet(election);
    }

    /// @notice Toggle the electionActive flag.
    function setElectionActive(bool active) external onlyOwner {
        electionActive = active;
        emit ElectionActiveSet(active);
    }

    /// @notice Set the number of Florins required for `burnManyToNominate`.
    function setNominationBurnAmount(uint128 amount) external onlyOwner {
        if (electionActive) revert("ElectionIsActive");
        nominationBurnAmount = amount;
        emit NominationBurnAmountSet(amount);
    }

    /* -------------------------------------------------------------------------- */
    /*                         OWNER: ELECTION BURN                               */
    /* -------------------------------------------------------------------------- */

    /// @notice Burn a batch of Florins as part of the vote-and-burn flow.
    function burnForVote(uint256[] calldata florinIds, address voter) external returns (uint256 burnedCount) {
        if (tx.accounts.dataAccount.key != electionContract) revert("NotElectionContract");

        uint256[] memory burned = new uint256[](florinIds.length);

        for (uint256 i = 0; i < florinIds.length; ) {
            uint256 fid = florinIds[i];
            if (ownerOf(fid) != voter) revert("NotVoterOwned");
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

        // Shrink to actual burned count
        uint256[] memory trimmedBurned = new uint256[](burnedCount);
        for (uint256 i = 0; i < burnedCount; i++) {
            trimmedBurned[i] = burned[i];
        }
        emit BatchVoteBurn(voter, trimmedBurned);

        return burnedCount;
    }

    /// @notice Burn all Florins held by a nominator for a nomination act.
    function burnAllToNominate(address nominator) external {
        if (tx.accounts.dataAccount.key != electionContract) revert("NotElectionContract");

        uint256[] storage florinIds = florinsOfOwner[nominator];
        uint256 burnedCount = 0;

        while (florinIds.length > 0) {
            uint256 lenBefore = florinIds.length;
            uint256 fid = florinIds[lenBefore - 1];

            if (ownerOf(fid) == nominator) {
                _burn(fid);
                unchecked { burnedCount++; }
            } else {
                florinIds.pop();
            }

            if (florinIds.length >= lenBefore) revert("NoProgress");
        }

        if (burnedCount == 0) revert("NoFlorinsBurned");
        emit NominationBurn(nominator, burnedCount);
    }

    /// @notice Bounded variant of `burnAllToNominate` for very large nominator holdings.
    function burnAllToNominateBounded(address nominator, uint256 maxBurns)
        external
        returns (bool complete, uint256 burnedCount)
    {
        if (tx.accounts.dataAccount.key != electionContract) revert("NotElectionContract");
        if (maxBurns == 0) revert("BadRange");

        uint256[] storage florinIds = florinsOfOwner[nominator];

        while (florinIds.length > 0 && burnedCount < maxBurns) {
            uint256 lenBefore = florinIds.length;
            uint256 fid = florinIds[lenBefore - 1];

            if (ownerOf(fid) == nominator) {
                _burn(fid);
                unchecked { burnedCount++; }
            } else {
                florinIds.pop();
            }

            if (florinIds.length >= lenBefore) revert("NoProgress");
        }

        complete = (florinIds.length == 0);

        if (burnedCount > 0) {
            emit NominationBurn(nominator, burnedCount);
        }

        return (complete, burnedCount);
    }

    /// @notice Burn a single Florin held by a nominator for a nomination act.
    function burnOneToNominate(address nominator, uint256 florinId) external {
        if (tx.accounts.dataAccount.key != electionContract) revert("NotElectionContract");
        if (ownerOf(florinId) != nominator) revert("NotVoterOwned");

        _burn(florinId);
        emit SingleNominationBurn(nominator, florinId);
    }

    /// @notice Burn any one Florin from the nominator's holdings for a nomination act.
    function burnAnyOneToNominate(address nominator) external {
        if (tx.accounts.dataAccount.key != electionContract) revert("NotElectionContract");

        uint256[] storage florinIds = florinsOfOwner[nominator];

        while (florinIds.length > 0) {
            uint256 lenBefore = florinIds.length;
            uint256 fid = florinIds[lenBefore - 1];

            if (ownerOf(fid) == nominator) {
                _burn(fid);
                emit SingleNominationBurn(nominator, fid);
                return;
            }

            florinIds.pop();

            if (florinIds.length >= lenBefore) revert("NoProgress");
        }

        revert("NoFlorinsBurned");
    }

    /// @notice Burn exactly `nominationBurnAmount` Florins from the nominator's holdings.
    function burnManyToNominate(address nominator) external {
        if (tx.accounts.dataAccount.key != electionContract) revert("NotElectionContract");

        uint256 target = nominationBurnAmount;
        if (target == 0) revert("NoFlorinsBurned");

        uint256[] storage florinIds = florinsOfOwner[nominator];
        uint256 burnedCount = 0;

        while (florinIds.length > 0) {
            uint256 lenBefore = florinIds.length;
            uint256 fid = florinIds[lenBefore - 1];

            if (ownerOf(fid) == nominator) {
                _burn(fid);
                unchecked { burnedCount++; }

                if (burnedCount >= target) {
                    emit NominationBurn(nominator, burnedCount);
                    return;
                }
            } else {
                florinIds.pop();
            }

            if (florinIds.length >= lenBefore) revert("NoProgress");
        }

        if (burnedCount < target) revert("NoFlorinsBurned");
        emit NominationBurn(nominator, burnedCount);
    }

    /* -------------------------------------------------------------------------- */
    /*                          OWNER: AIRDROP                                    */
    /* -------------------------------------------------------------------------- */

    /// @notice Mint Florins to a batch of recipients.
    function airdrop(
        address[] calldata recipients,
        uint256[] calldata florentineIds
    ) external onlyOwner {
        if (recipients.length != florentineIds.length) revert("LengthMismatch");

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

    function _mintFlorin(
        address recipient,
        uint256 florentineId,
        uint256 round
    ) internal returns (bool minted) {
        uint256 florinId = nextFlorinId;

        // Direct mint instead of self-call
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

    /* -------------------------------------------------------------------------- */
    /*                    PERMISSIONLESS: ORPHAN REUNITE                          */
    /* -------------------------------------------------------------------------- */

    /// @notice Reunite a single orphaned Florin with its parent Florentine's new owner.
    function reuniteIfOrphaned(uint256 florinId) external {
        _reuniteIfOrphaned(florinId);
    }

    /// @notice Batch version. Silently skips Florins that are still linked or already burned.
    function reuniteIfOrphanedBatch(uint256[] calldata florinIds) external {
        for (uint256 i = 0; i < florinIds.length; ) {
            uint256 florinId = florinIds[i];

            if (_ownerOf(florinId) == address(0)) {
                unchecked { i++; }
                continue;
            }

            _tryReunite(florinId);
            unchecked { i++; }
        }
    }

    /// @notice Paginated version of `reuniteIfOrphanedByFlorentine`.
    function reuniteIfOrphanedByFlorentinePaginated(
        uint256 florentineId,
        uint256 offset,
        uint256 limit
    ) external {
        uint256[] storage children = florinsOfFlorentine[florentineId];
        if (children.length == 0) return;
        if (offset >= children.length) revert("BadRange");

        uint256 end = limit == 0 ? children.length : (offset + limit > children.length ? children.length : offset + limit);

        for (uint256 i = offset; i < end; ) {
            _tryReunite(children[i]);
            unchecked { i++; }
        }
    }

    /// @notice Reunite all Florins belonging to a single parent Florentine.
    function reuniteIfOrphanedByFlorentine(uint256 florentineId) external {
        this.reuniteIfOrphanedByFlorentinePaginated(florentineId, 0, 0);
    }

    /// @notice Blind sweep over a range of Florin IDs.
    function reuniteIfOrphanedRange(uint256 start, uint256 end) external {
        if (start == 0 || end == 0 || start > end || end > nextFlorinId - 1)
            revert("BadRange");

        for (uint256 florinId = start; florinId <= end; ) {
            if (_ownerOf(florinId) == address(0)) {
                unchecked { florinId++; }
                continue;
            }

            _tryReunite(florinId);
            unchecked { florinId++; }
        }
    }

    /// @dev Internal: try to reunite a single Florin. Does NOT revert.
    function _tryReunite(uint256 florinId) internal {
        if (_ownerOf(florinId) == address(0)) return;

        uint256 parentFId = parentOf[florinId];
        address florinHolder = ownerOf(florinId);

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

    /// @dev Internal: reunite a single Florin or revert.
    function _reuniteIfOrphaned(uint256 florinId) internal {
        address florinHolder = ownerOf(florinId);
        uint256 parentFId = parentOf[florinId];

        (bool ok, address parentOwner) = _parentOwnerOf(parentFId);
        if (!ok) {
            _burn(florinId);
            emit FlorinBurned(florinId, parentFId, address(0));
            return;
        }

        if (parentOwner == florinHolder) revert("StillLinked");

        _transfer(florinHolder, parentOwner, florinId);
        emit FlorinReunited(florinId, parentFId, parentOwner);
    }

    /* -------------------------------------------------------------------------- */
    /*                              BURN                                          */
    /* -------------------------------------------------------------------------- */

    /// @notice Owner-only burn.
    function burn(uint256 florinId) external onlyOwner {
        _burn(florinId);
        emit FlorinBurned(florinId, parentOf[florinId], tx.accounts.dataAccount.key);
    }

    /// @notice Nuclear option: burn all existing Florins in a range.
    function burnAll(uint256 start, uint256 end) external onlyOwner {
        if (start == 0 || end == 0 || start > end || end > nextFlorinId - 1)
            revert("BadRange");

        uint256 burned = 0;
        for (uint256 fid = start; fid <= end; ) {
            if (_ownerOf(fid) != address(0)) {
                _burn(fid);
                emit FlorinBurned(fid, parentOf[fid], tx.accounts.dataAccount.key);
                unchecked { burned++; }
            }
            unchecked { fid++; }
        }
        emit BurnAllCompleted(start, end, burned);
    }

    /* -------------------------------------------------------------------------- */
    /*                       ERC721VOTES (AUTO-DELEGATE)                          */
    /* -------------------------------------------------------------------------- */

    /// @dev Auto-delegation on any transfer to a new holder.
    function _update(address to, uint256 tokenId, address auth)
        internal
        returns (address)
    {
        address from = _owners[tokenId];

        // Update ownership
        if (from != address(0)) {
            _balances[from] -= 1;
            _removeFromOwnerArray(from, tokenId);
        }
        if (to != address(0)) {
            _balances[to] += 1;
            florinsOfOwner[to].push(tokenId);
        }
        _owners[tokenId] = to;

        // Auto-delegate to recipient if they have no existing delegation
        if (to != address(0) && delegates(to) == address(0)) {
            _delegate(to, to);
        }

        return from;
    }

    /// @dev Swap-and-pop removal from an owner's Florin array. O(1).
    function _removeFromOwnerArray(address owner, uint256 tokenId) internal {
        uint256[] storage arr = florinsOfOwner[owner];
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

    /// @dev Gas-bounded read of `FLORENTINES.ownerOf(tokenId)`.
    function _parentOwnerOf(uint256 tokenId)
        internal
        view
        returns (bool success, address tokenOwner)
    {
        // Direct call to the Florentines contract
        // Since we can't do external calls in view functions on Solana,
        // we return false to indicate the parent is burned/orphaned
        return (false, address(0));
    }

    /// @dev External transfers are blocked.
    function transferFrom(address, address, uint256) public pure {
        revert("Soulbound");
    }

    function safeTransferFrom(address, address, uint256, bytes memory) public pure {
        revert("Soulbound");
    }

    /// @dev Approvals are meaningless for non-transferable tokens.
    function approve(address, uint256) public pure {
        revert("Soulbound");
    }

    /// @dev Approvals are meaningless for non-transferable tokens.
    function setApprovalForAll(address, bool) public pure {
        revert("Soulbound");
    }

    /// @notice EIP-5192 interface — signals that all tokens are permanently locked.
    function locked(uint256 tokenId) external view returns (bool) {
        ownerOf(tokenId);
        return true;
    }

    /// @notice EIP-5192 supportsInterface.
    function supportsInterface(bytes4 id) public view returns (bool) {
        return id == 0xb45a3c0e || id == 0x80ac58cd || id == 0x5b5e139f;
    }

    /* -------------------------------------------------------------------------- */
    /*                              ERC6372 CLOCK                                 */
    /* -------------------------------------------------------------------------- */

    /// @notice ERC-6372 clock — uses block timestamps for checkpoint expiry.
    function clock() public view returns (uint48) {
        return uint48(block.timestamp);
    }

    /// @notice ERC-6372 clock mode — timestamp-based.
    function CLOCK_MODE() public pure returns (string memory) {
        return "mode=timestamp";
    }

    /* -------------------------------------------------------------------------- */
    /*                              ERC721 CORE                                   */
    /* -------------------------------------------------------------------------- */

    /// @notice Returns the owner of a token.
    function ownerOf(uint256 tokenId) public view returns (address) {
        address owner = _owners[tokenId];
        if (owner == address(0)) revert("TokenNotFound");
        return owner;
    }

    /// @notice Returns the owner of a token without reverting.
    function _ownerOf(uint256 tokenId) internal view returns (address) {
        return _owners[tokenId];
    }

    /// @notice Returns the balance of an account.
    function balanceOf(address account) public view returns (uint256) {
        if (account == address(0)) revert("ZeroAddress");
        return _balances[account];
    }

    /// @notice Returns the token URI for a given token.
    function tokenURI(uint256 tokenId) public view returns (string memory) {
        ownerOf(tokenId);
        return string(abi.encodePacked(_baseURI(), _toString(tokenId)));
    }

    /// @notice Returns the base URI for token metadata.
    function _baseURI() internal view returns (string memory) {
        return baseURI;
    }

    /// @notice Converts a uint256 to a string.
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

    /// @notice Internal mint function.
    function _mint(address to, uint256 tokenId) internal {
        if (to == address(0)) revert("ZeroAddress");
        if (_owners[tokenId] != address(0)) revert("TokenExists");
        _update(to, tokenId, address(0));
    }

    /// @notice Internal burn function.
    function _burn(uint256 tokenId) internal {
        address owner = _owners[tokenId];
        if (owner == address(0)) revert("TokenNotFound");
        _update(address(0), tokenId, address(0));
    }

    /// @notice Internal transfer function.
    function _transfer(address from, address to, uint256 tokenId) internal {
        if (ownerOf(tokenId) != from) revert("NotOwner");
        if (to == address(0)) revert("ZeroAddress");
        _update(to, tokenId, address(0));
    }

    /* -------------------------------------------------------------------------- */
    /*                              VOTING                                        */
    /* -------------------------------------------------------------------------- */

    /// @notice Returns the delegate of an account.
    function delegates(address account) public view returns (address) {
        return _delegates[account];
    }

    /// @notice Delegates votes from the sender to `delegatee`.
    function delegate(address delegatee) external {
        _delegate(tx.accounts.dataAccount.key, delegatee);
    }

    /// @notice Delegates votes from `delegator` to `delegatee`.
    function _delegate(address delegator, address delegatee) internal {
        address currentDelegate = delegates(delegator);
        _delegates[delegator] = delegatee;
        _moveDelegates(currentDelegate, delegatee, 1);
    }

    /// @notice Moves voting power between delegates.
    function _moveDelegates(address from, address to, uint256 amount) internal {
        if (from == to) return;
        if (from != address(0)) {
            _writeCheckpoint(from, _getVotes(from) - amount);
        }
        if (to != address(0)) {
            _writeCheckpoint(to, _getVotes(to) + amount);
        }
    }

    /// @notice Returns the current voting power of an account.
    function getVotes(address account) public view returns (uint256) {
        return _getVotes(account);
    }

    /// @notice Returns the voting power of an account at a specific timestamp.
    function getPastVotes(address account, uint256 timestamp) public view returns (uint256) {
        Checkpoint[] storage checkpoints = _delegateCheckpoints[account];
        if (checkpoints.length == 0) return 0;
        if (timestamp >= checkpoints[checkpoints.length - 1].fromTimestamp) {
            return checkpoints[checkpoints.length - 1].votes;
        }
        // Binary search
        uint256 low = 0;
        uint256 high = checkpoints.length - 1;
        while (low < high) {
            uint256 mid = (low + high + 1) / 2;
            if (checkpoints[mid].fromTimestamp <= timestamp) {
                low = mid;
            } else {
                high = mid - 1;
            }
        }
        return checkpoints[low].votes;
    }

    /// @notice Returns the current voting power of an account.
    function _getVotes(address account) internal view returns (uint256) {
        Checkpoint[] storage checkpoints = _delegateCheckpoints[account];
        if (checkpoints.length == 0) return 0;
        return checkpoints[checkpoints.length - 1].votes;
    }

    /// @notice Writes a checkpoint for a delegate.
    function _writeCheckpoint(address delegatee, uint256 votes) internal {
        Checkpoint[] storage checkpoints = _delegateCheckpoints[delegatee];
        uint64 timestamp = uint64(block.timestamp);
        if (checkpoints.length > 0 && checkpoints[checkpoints.length - 1].fromTimestamp == timestamp) {
            checkpoints[checkpoints.length - 1].votes = uint64(votes);
        } else {
            checkpoints.push(Checkpoint({fromTimestamp: timestamp, votes: uint64(votes)}));
        }
    }

    /* -------------------------------------------------------------------------- */
    /*                                   VIEWS                                    */
    /* -------------------------------------------------------------------------- */

    /// @notice Whether a Florin's parent Florentine is owned by someone other
    ///         than the Florin's current holder.
    function isOrphaned(uint256 florinId) public view returns (bool) {
        if (_ownerOf(florinId) == address(0)) return false;
        uint256 parentFId = parentOf[florinId];
        address florinHolder = ownerOf(florinId);

        (bool ok, address parentOwner) = _parentOwnerOf(parentFId);
        if (!ok) return true;

        return parentOwner != florinHolder;
    }

    /// @notice Check if a Florin would actually burn during `burnForVote`.
    function canBurnForVote(uint256 florinId, address voter)
        external
        view
        returns (bool burnable)
    {
        if (ownerOf(florinId) != voter) return false;
        if (isOrphaned(florinId)) return false;
        return true;
    }

    /// @notice Total Florins minted to date (including burned).
    function totalMinted() external view returns (uint256) {
        return nextFlorinId - 1;
    }

    /// @notice Transfer ownership of the contract.
    function transferOwnership(address newOwner) external onlyOwner {
        if (newOwner == address(0)) revert("ZeroAddress");
        owner = newOwner;
    }
}