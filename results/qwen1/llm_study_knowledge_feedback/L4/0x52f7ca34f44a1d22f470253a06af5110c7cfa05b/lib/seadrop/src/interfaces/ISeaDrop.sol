// SPDX-License-Identifier: MIT

struct AllowListData {
    bytes32 merkleRoot;
    string publicKeyURIs;
    string allowListURI;
}

struct MintParams {
    uint64 mintPrice;
    uint64 maxTotalMintableByWallet;
    uint64 startTime;
    uint64 endTime;
    uint64 dropStageIndex;
    uint64 maxTokenSupplyForStage;
    uint64 feeBps;
    bool restrictFeeRecipients;
}

struct PublicDrop {
    uint64 mintPrice;
    uint64 startTime;
    uint64 endTime;
    uint64 maxTotalMintableByWallet;
    uint64 feeBps;
    bool restrictFeeRecipients;
}

struct TokenGatedDropStage {
    uint64 mintPrice;
    uint64 maxTotalMintableByWallet;
    uint64 startTime;
    uint64 endTime;
    uint64 dropStageIndex;
    uint64 maxTokenSupplyForStage;
    uint64 feeBps;
    bool restrictFeeRecipients;
}

struct TokenGatedMintParams {
    address allowedNftToken;
    uint64[] allowedNftTokenIds;
}

struct SignedMintValidationParams {
    uint64 minMintPrice;
    uint64 maxMaxTotalMintableByWallet;
    uint64 minStartTime;
    uint64 maxEndTime;
    uint64 maxMaxTokenSupplyForStage;
    uint64 minFeeBps;
    uint64 maxFeeBps;
}

interface ISeaDrop {
    function mintPublic(
        address nftContract,
        address feeRecipient,
        address minterIfNotPayer,
        uint64 quantity
    ) external;

    function mintAllowList(
        address nftContract,
        address feeRecipient,
        address minterIfNotPayer,
        uint64 quantity,
        MintParams calldata mintParams,
        bytes32[] calldata proof
    ) external;

    function mintSigned(
        address nftContract,
        address feeRecipient,
        address minterIfNotPayer,
        uint64 quantity,
        MintParams calldata mintParams,
        uint64 salt,
        bytes calldata signature
    ) external;

    function mintAllowedTokenHolder(
        address nftContract,
        address feeRecipient,
        address minterIfNotPayer,
        TokenGatedMintParams calldata mintParams
    ) external;

    function updateDropURI(string calldata dropURI) external;

    function updatePublicDrop(PublicDrop calldata publicDrop) external;

    function updateAllowList(AllowListData calldata allowListData) external;

    function updateTokenGatedDrop(
        address allowedNftToken,
        TokenGatedDropStage calldata dropStage
    ) external;

    function updateCreatorPayoutAddress(address payoutAddress) external;

    function updateAllowedFeeRecipient(address feeRecipient, bool allowed)
        external;

    function updateSignedMintValidationParams(
        address signer,
        SignedMintValidationParams calldata signedMintValidationParams
    ) external;

    function updatePayer(address payer, bool allowed) external;

    function getPublicDrop(address nftContract)
        external
        view
        returns (PublicDrop memory);

    function getCreatorPayoutAddress(address nftContract)
        external
        view
        returns (address);

    function getAllowListMerkleRoot(address nftContract)
        external
        view
        returns (bytes32);

    function getFeeRecipientIsAllowed(address nftContract, address feeRecipient)
        external
        view
        returns (bool);

    function getAllowedFeeRecipients(address nftContract)
        external
        view
        returns (address[] memory);

    function getSigners(address nftContract)
        external
        view
        returns (address[] memory);

    function getSignedMintValidationParams(address nftContract, address signer)
        external
        view
        returns (SignedMintValidationParams memory);

    function getPayers(address nftContract)
        external
        view
        returns (address[] memory);

    function getPayerIsAllowed(address nftContract, address payer)
        external
        view
        returns (bool);

    function getTokenGatedAllowedTokens(address nftContract)
        external
        view
        returns (address[] memory);

    function getTokenGatedDrop(address nftContract, address allowedNftToken)
        external
        view
        returns (TokenGatedDropStage memory);

    function getAllowedNftTokenIdIsRedeemed(
        address nftContract,
        address allowedNftToken,
        uint64 allowedNftTokenId
    ) external view returns (bool);
}