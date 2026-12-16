// SPDX-License-Identifier: MIT

@program_id("B1upetsCoreProgram11111111111111111111111111")
interface IBlupetsCore {
    struct TokenState {
        uint8 stage;
        uint8 lineage;
        uint8 form;
        uint8 vibe;
        uint8 flags;
        uint32 parentA;
        uint32 parentB;
        uint64 updatedAt;
    }

    @account(state)
    function ownerOf(uint64 tokenId) external view returns (address);

    @account(state)
    function tokenState(uint64 tokenId) external view returns (TokenState memory);

    @account(state)
    function isEngine(address engine) external view returns (bool);

    @account(state)
    function isTokenLocked(uint64 tokenId) external view returns (bool);

    @mutableSigner(authority)
    @account(state)
    function lockToken(uint64 tokenId) external;

    @mutableSigner(authority)
    @account(state)
    function unlockToken(uint64 tokenId) external;

    @mutableSigner(authority)
    @account(state)
    function evolve(uint64 tokenId, TokenState calldata nextState) external;

    @mutableSigner(authority)
    @account(state)
    function burnForMerge(uint64 tokenId) external;

    @mutableSigner(authority)
    @account(state)
    function notifyMetadataUpdate(uint64 tokenId) external;

    @mutableSigner(authority)
    @account(state)
    function notifyBatchMetadataUpdate(uint64 fromTokenId, uint64 toTokenId) external;
}