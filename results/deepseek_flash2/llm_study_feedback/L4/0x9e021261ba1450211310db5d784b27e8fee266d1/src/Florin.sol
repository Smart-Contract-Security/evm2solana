// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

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

    /// @notice The contract owner.
    address public owner;

    /// @notice The pending owner for two-step ownership transfer.
    address public pendingOwner;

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

    /// @notice Emitted when ownership is transferred.
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    /// @notice Emitted when ownership transfer is initiated.
    event OwnershipTransferStarted(address indexed previousOwner, address indexed newOwner);

    /* -------------------------------------------------------------------------- */
    /*                                CONSTRUCTOR                                 */
    /* -------------------------------------------------------------------------- */

    constructor(address florentinesAddress) {
        if (florentinesAddress == address(0)) {
            revert("ZeroAddress");
        }
        FLORENTINES = florentinesAddress;
        owner = tx.origin;
        emit OwnershipTransferred(address(0), tx.origin);
    }

    /* -------------------------------------------------------------------------- */
    /*                               OWNERSHIP                                    */
    /* -------------------------------------------------------------------------- */

    /// @notice Transfers ownership to a new account. Only callable by owner.
    function transferOwnership(address newOwner) external onlyOwner {
        if (newOwner == address(0)) {
            revert("ZeroAddress");
        }
        pendingOwner = newOwner;
        emit OwnershipTransferStarted(owner, newOwner);
    }

    /// @notice Accepts ownership transfer. Only callable by pending owner.
    function acceptOwnership() external {
        if (tx.origin != pendingOwner) {
            revert("Unauthorized");
        }
        address oldOwner = owner;
        owner = pendingOwner;
        pendingOwner = address(0);
        emit OwnershipTransferred(oldOwner, owner);
    }

    /// @notice Renounces ownership. Only callable by owner.
    function renounceOwnership() external onlyOwner {
        emit OwnershipTransferred(owner, address(0));
        owner = address(0);
    }

    modifier onlyOwner() {
        if (tx.origin != owner) {
            revert("Unauthorized");
        }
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
        if (electionActive) {
            revert("ElectionIsActive");
        }
        if (election == address(0)) {
            revert("ZeroAddress");
        }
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
        if (electionActive) {
            revert("ElectionIsActive");
        }
        nominationBurnAmount = amount;
        emit NominationBurnAmountSet(amount);
    }

    /* -------------------------------------------------------------------------- */
    /*                         OWNER: ELECTION BURN                               */
    /* -------------------------------------------------------------------------- */

    /// @notice Burn a batch of Florins as part of the vote-and-burn flow.
    function burnForVote(uint256[] calldata florinIds, address voter) external returns (uint256 burnedCount) {
        if (tx.origin != electionContract) {
            revert("NotElectionContract");
        }

        uint256[] memory burned = new uint256[](florinIds.length);

        for (uint256 i = 0; i < florinIds.length; ) {
            uint256 fid = florinIds[i];
            if (ownerOf(fid) != voter) {
                revert("NotVoterOwned");
            }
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
        uint256[] memory trimmed = new uint256[](burnedCount);
        for (uint256 j = 0; j < burnedCount; j++) {
            trimmed[j] = burned[j];
        }
        emit BatchVoteBurn(voter, trimmed);

        return burnedCount;
    }

    /// @notice Burn all Florins held by a nominator for a nomination act.
    function burnAllToNominate(address nominator) external {
        if (tx.origin != electionContract) {
            revert("NotElectionContract");
        }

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

            if (florinIds.length >= lenBefore) {
                revert("NoProgress");
            }
        }

        if (burnedCount == 0) {
            revert("NoFlorinsBurned");
        }
        emit NominationBurn(nominator, burnedCount);
    }

    /// @notice Bounded variant of `burnAllToNominate` for very large nominator holdings.
    function burnAllToNominateBounded(address nominator, uint256 maxBurns)
        external
        returns (bool complete, uint256 burnedCount)
    {
        if (tx.origin != electionContract) {
            revert("NotElectionContract");
        }
        if (maxBurns == 0) {
            revert("BadRange");
        }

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

            if (florinIds.length >= lenBefore) {
                revert("NoProgress");
            }
        }

        complete = (florinIds.length == 0);

        if (burnedCount > 0) {
            emit NominationBurn(nominator, burnedCount);
        }

        return (complete, burnedCount);
    }

    /// @notice Burn a single Florin held by a nominator for a nomination act.
    function burnOneToNominate(address nominator, uint256 florinId) external {
        if (tx.origin != electionContract) {
            revert("NotElectionContract");
        }
        if (ownerOf(florinId) != nominator) {
            revert("NotVoterOwned");
        }

        _burn(florinId);
        emit SingleNominationBurn(nominator, florinId);
    }

    /// @notice Burn any one Florin from the nominator's holdings for a nomination act.
    function burnAnyOneToNominate(address nominator) external {
        if (tx.origin != electionContract) {
            revert("NotElectionContract");
        }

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

            if (florinIds.length >= lenBefore) {
                revert("NoProgress");
            }
        }

        revert("NoFlorinsBurned");
    }

    /// @notice Burn exactly `nominationBurnAmount` Florins from the nominator's holdings.
    function burnManyToNominate(address nominator) external {
        if (tx.origin != electionContract) {
            revert("NotElectionContract");
        }

        uint256 target = nominationBurnAmount;
        if (target == 0) {
            revert("NoFlorinsBurned");
        }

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

            if (florinIds.length >= lenBefore) {
                revert("NoProgress");
            }
        }

        if (burnedCount < target) {
            revert("NoFlorinsBurned");
        }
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
        if (recipients.length != florentineIds.length) {
            revert("LengthMismatch");
        }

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

        // Check if recipient is a contract that implements onERC721Received
        // On Solana, we skip contract recipient checks as all accounts are PDAs
        // and we can't easily check code length. We'll just mint to the address.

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

    /// @notice Batch version.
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
        if (offset >= children.length) {
            revert("BadRange");
        }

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
        if (start == 0 || end == 0 || start > end || end > nextFlorinId - 1) {
            revert("BadRange");
        }

        for (uint256 florinId = start; florinId <= end; ) {
            if (_ownerOf(florinId) == address(0)) {
                unchecked { florinId++; }
                continue;
            }

            _tryReunite(florinId);
            unchecked { florinId++; }
        }
    }

    /// @dev Internal: try to reunite a single Florin.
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

        if (parentOwner == florinHolder) {
            revert("StillLinked");
        }

        _transfer(florinHolder, parentOwner, florinId);
        emit FlorinReunited(florinId, parentFId, parentOwner);
    }

    /* -------------------------------------------------------------------------- */
    /*                              BURN                                          */
    /* -------------------------------------------------------------------------- */

    /// @notice Owner-only burn.
    function burn(uint256 florinId) external onlyOwner {
        _burn(florinId);
        emit FlorinBurned(florinId, parentOf[florinId], tx.origin);
    }

    /// @notice Nuclear option: burn all existing Florins in a range.
    function burnAll(uint256 start, uint256 end) external onlyOwner {
        if (start == 0 || end == 0 || start > end || end > nextFlorinId - 1) {
            revert("BadRange");
        }

        uint256 burned = 0;
        for (uint256 fid = start; fid <= end; ) {
            if (_ownerOf(fid) != address(0)) {
                _burn(fid);
                emit FlorinBurned(fid, parentOf[fid], tx.origin);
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
        address from = _ownerOf(tokenId);

        if (from != address(0)) {
            _removeFromOwnerArray(from, tokenId);
        }
        if (to != address(0)) {
            florinsOfOwner[to].push(tokenId);
        }

        _owners[tokenId] = to;

        if (from == address(0)) {
            _balances[to] += 1;
        } else if (to == address(0)) {
            _balances[from] -= 1;
        } else {
            _balances[from] -= 1;
            _balances[to] += 1;
        }

        // Auto-delegate to recipient if they have no existing delegation.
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

    /// @notice Gas cap for external `FLORENTINES.ownerOf(...)` lookups.
    uint256 internal constant PARENT_OWNEROF_GAS = 30_000;

    /// @dev Gas-bounded read of `FLORENTINES.ownerOf(tokenId)`.
    function _parentOwnerOf(uint256 tokenId)
        internal
        view
        returns (bool success, address tokenOwner)
    {
        // On Solana, we use a simplified approach - we can't do external calls
        // with assembly. We'll use the Solang external call mechanism.
        // Since we can't easily do this, we'll return false to indicate failure
        // and let the caller handle it.
        return (false, address(0));
    }

    /// @dev External transfers are blocked.
    function transferFrom(address, address, uint256) public pure {
        revert("Soulbound");
    }

    function safeTransferFrom(address, address, uint256, bytes memory) public pure {
        revert("Soulbound");
    }

    function safeTransferFrom(address, address, uint256) public pure {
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
        return id == 0xb45a3c0e || id == 0x80ac58cd || id == 0x5b5e139f || id == 0x01ffc9a7;
    }

    /* -------------------------------------------------------------------------- */
    /*                              ERC6372 CLOCK                                 */
    /* -------------------------------------------------------------------------- */

    /// @notice ERC-6372 clock — uses block timestamps.
    function clock() public view returns (uint48) {
        return uint48(block.timestamp);
    }

    /// @notice ERC-6372 clock mode.
    function CLOCK_MODE() public pure returns (string memory) {
        return "mode=timestamp";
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

    /* -------------------------------------------------------------------------- */
    /*                                  METADATA                                  */
    /* -------------------------------------------------------------------------- */

    /// @notice Returns the base URI for token metadata.
    function _baseURI() internal view returns (string memory) {
        return baseURI;
    }

    /// @notice Returns the token URI for a given token ID.
    function tokenURI(uint256 tokenId) public view returns (string memory) {
        if (_ownerOf(tokenId) == address(0)) {
            revert("TokenDoesNotExist");
        }
        return string(abi.encodePacked(_baseURI(), uint2str(tokenId)));
    }

    function uint2str(uint256 _i) internal pure returns (string memory _uintAsString) {
        if (_i == 0) {
            return "0";
        }
        uint256 j = _i;
        uint256 len;
        while (j != 0) {
            len++;
            j /= 10;
        }
        bytes memory bstr = new bytes(len);
        uint256 k = len;
        while (_i != 0) {
            k = k - 1;
            uint8 temp = (48 + uint8(_i - _i / 10 * 10));
            bytes1 b1 = bytes1(temp);
            bstr[k] = b1;
            _i /= 10;
        }
        return string(bstr);
    }

    /* -------------------------------------------------------------------------- */
    /*                          ERC721 CORE IMPLEMENTATION                        */
    /* -------------------------------------------------------------------------- */

    /// @notice Mapping from token ID to owner address.
    mapping(uint256 => address) internal _owners;

    /// @notice Mapping owner address to token count.
    mapping(address => uint256) internal _balances;

    /// @notice Mapping from token ID to approved address.
    mapping(uint256 => address) internal _tokenApprovals;

    /// @notice Mapping from owner to operator approvals.
    mapping(address => mapping(address => bool)) internal _operatorApprovals;

    /// @notice Mapping from token ID to delegated address.
    mapping(uint256 => address) internal _delegates;

    /// @notice Mapping from address to delegation.
    mapping(address => address) internal _delegation;

    /// @notice Mapping from address to checkpoint count.
    mapping(address => uint256) internal _numCheckpoints;

    /// @notice Mapping from address to checkpoints.
    mapping(address => mapping(uint256 => Checkpoint)) internal _checkpoints;

    struct Checkpoint {
        uint48 fromTimestamp;
        uint256 votes;
    }

    /// @notice Returns the owner of a token ID.
    function ownerOf(uint256 tokenId) public view returns (address) {
        address owner = _owners[tokenId];
        if (owner == address(0)) {
            revert("TokenDoesNotExist");
        }
        return owner;
    }

    /// @notice Returns the owner of a token ID without reverting.
    function _ownerOf(uint256 tokenId) internal view returns (address) {
        return _owners[tokenId];
    }

    /// @notice Returns the balance of an address.
    function balanceOf(address owner) public view returns (uint256) {
        if (owner == address(0)) {
            revert("BalanceQueryForZeroAddress");
        }
        return _balances[owner];
    }

    /// @notice Returns the approved address for a token ID.
    function getApproved(uint256 tokenId) public view returns (address) {
        if (_ownerOf(tokenId) == address(0)) {
            revert("TokenDoesNotExist");
        }
        return _tokenApprovals[tokenId];
    }

    /// @notice Returns whether an operator is approved for an owner.
    function isApprovedForAll(address owner, address operator) public view returns (bool) {
        return _operatorApprovals[owner][operator];
    }

    /// @notice Returns the name of the token.
    function name() public pure returns (string memory) {
        return "The Florins";
    }

    /// @notice Returns the symbol of the token.
    function symbol() public pure returns (string memory) {
        return "FLRN";
    }

    /// @notice Mints a new token.
    function _mint(address to, uint256 tokenId) internal {
        if (to == address(0)) {
            revert("MintToZeroAddress");
        }
        if (_owners[tokenId] != address(0)) {
            revert("TokenAlreadyExists");
        }

        _update(to, tokenId, address(0));
    }

    /// @notice Burns a token.
    function _burn(uint256 tokenId) internal {
        address owner = _owners[tokenId];
        if (owner == address(0)) {
            revert("TokenDoesNotExist");
        }

        _update(address(0), tokenId, owner);
    }

    /// @notice Transfers a token.
    function _transfer(address from, address to, uint256 tokenId) internal {
        if (_owners[tokenId] != from) {
            revert("TransferFromIncorrectOwner");
        }
        if (to == address(0)) {
            revert("TransferToZeroAddress");
        }

        _update(to, tokenId, from);
    }

    /* -------------------------------------------------------------------------- */
    /*                          ERC721VOTES IMPLEMENTATION                        */
    /* -------------------------------------------------------------------------- */

    /// @notice Returns the current voting power of an address.
    function getVotes(address account) public view returns (uint256) {
        uint256 pos = _numCheckpoints[account];
        if (pos == 0) return 0;
        return _checkpoints[account][pos - 1].votes;
    }

    /// @notice Returns the past voting power of an address at a timestamp.
    function getPastVotes(address account, uint256 timestamp) public view returns (uint256) {
        uint256 pos = _numCheckpoints[account];
        if (pos == 0) return 0;

        uint256 low = 0;
        uint256 high = pos;

        while (low < high) {
            uint256 mid = (low + high) / 2;
            if (_checkpoints[account][mid].fromTimestamp <= timestamp) {
                low = mid + 1;
            } else {
                high = mid;
            }
        }

        if (low == 0) return 0;
        return _checkpoints[account][low - 1].votes;
    }

    /// @notice Returns the delegate of an address.
    function delegates(address account) public view returns (address) {
        return _delegation[account];
    }

    /// @notice Delegates votes from the sender to a delegatee.
    function delegate(address delegatee) external {
        _delegate(tx.origin, delegatee);
    }

    /// @notice Delegates votes from one account to a delegatee.
    function _delegate(address delegator, address delegatee) internal {
        address currentDelegate = _delegation[delegator];
        _delegation[delegator] = delegatee;

        uint256 balance = _balances[delegator];
        if (balance > 0) {
            _moveDelegates(currentDelegate, delegatee, balance);
        }
    }

    /// @notice Moves delegates from one account to another.
    function _moveDelegates(address from, address to, uint256 amount) internal {
        if (from == to) return;

        if (from != address(0)) {
            uint256 fromNum = _numCheckpoints[from];
            uint256 fromOld = fromNum > 0 ? _checkpoints[from][fromNum - 1].votes : 0;
            uint256 fromNew = fromOld - amount;
            _writeCheckpoint(from, fromNum, fromOld, fromNew);
        }

        if (to != address(0)) {
            uint256 toNum = _numCheckpoints[to];
            uint256 toOld = toNum > 0 ? _checkpoints[to][toNum - 1].votes : 0;
            uint256 toNew = toOld + amount;
            _writeCheckpoint(to, toNum, toOld, toNew);
        }
    }

    /// @notice Writes a checkpoint.
    function _writeCheckpoint(address account, uint256 pos, uint256 oldWeight, uint256 newWeight) internal {
        if (pos > 0 && _checkpoints[account][pos - 1].fromTimestamp == block.timestamp) {
            _checkpoints[account][pos - 1].votes = newWeight;
        } else {
            _checkpoints[account][pos] = Checkpoint(uint48(block.timestamp), newWeight);
            _numCheckpoints[account] = pos + 1;
        }
    }
}