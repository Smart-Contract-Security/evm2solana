interface ISeaDropTokenContractMetadata {
    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
}

struct PublicDrop {
    uint64 mintPrice;
    uint64 startTime;
    uint64 endTime;
    uint64 maxTotalMintableByWallet;
    uint16 feeBps;
    bool restrictFeeRecipients;
}

struct AllowListData {
    address merkleRoot;
    string publicKeyURIs;
    string allowListURI;
}

struct TokenGatedDropStage {
    uint64 mintPrice;
    uint64 maxTotalMintableByWallet;
    uint64 startTime;
    uint64 endTime;
    uint16 dropStageIndex;
    uint16 maxTokenSupplyForStage;
    uint16 feeBps;
    bool restrictFeeRecipients;
}

struct SignedMintValidationParams {
    uint64 minMintPrice;
    uint64 maxMaxTotalMintableByWallet;
    uint64 minStartTime;
    uint64 maxEndTime;
    uint64 maxMaxTokenSupplyForStage;
    uint16 minFeeBps;
    uint16 maxFeeBps;
}

interface INonFungibleSeaDropToken is ISeaDropTokenContractMetadata {
    event AllowedSeaDropUpdated(address[] allowedSeaDrop);

    function updateAllowedSeaDrop(address[] calldata allowedSeaDrop) external;

    function mintSeaDrop(address minter, uint64 quantity) external;

    function getMintStats(address minter)
        external
        view
        returns (
            uint64 minterNumMinted,
            uint64 currentTotalSupply,
            uint64 maxSupply
        );

    function updatePublicDrop(
        address seaDropImpl,
        PublicDrop calldata publicDrop
    ) external;

    function updateAllowList(
        address seaDropImpl,
        AllowListData calldata allowListData
    ) external;

    function updateTokenGatedDrop(
        address seaDropImpl,
        address allowedNftToken,
        TokenGatedDropStage calldata dropStage
    ) external;

    function updateDropURI(address seaDropImpl, string calldata dropURI)
        external;

    function updateCreatorPayoutAddress(
        address seaDropImpl,
        address payoutAddress
    ) external;

    function updateAllowedFeeRecipient(
        address seaDropImpl,
        address feeRecipient,
        bool allowed
    ) external;

    function updateSignedMintValidationParams(
        address seaDropImpl,
        address signer,
        SignedMintValidationParams memory signedMintValidationParams
    ) external;

    function updatePayer(
        address seaDropImpl,
        address payer,
        bool allowed
    ) external;
}