struct PublicDrop {
    uint64 mintPrice;
    uint64 startTime;
    uint64 endTime;
    uint64 maxTotalMintableByWallet;
    uint16 feeBps;
    bool restrictFeeRecipients;
}

struct TokenGatedDropStage {
    uint64 mintPrice;
    uint64 maxTotalMintableByWallet;
    uint64 startTime;
    uint64 endTime;
    uint64 dropStageIndex;
    uint32 maxTokenSupplyForStage;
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

interface SeaDropErrorsAndEvents {
    event SeaDropMint(
        address nftContract,
        address minter,
        address feeRecipient,
        address payer,
        uint64 quantityMinted,
        uint64 unitMintPrice,
        uint64 feeBps,
        uint64 dropStageIndex
    );

    event PublicDropUpdated(
        address nftContract,
        PublicDrop publicDrop
    );

    event TokenGatedDropStageUpdated(
        address nftContract,
        address allowedNftToken,
        TokenGatedDropStage dropStage
    );

    event AllowListUpdated(
        address nftContract,
        bytes32 previousMerkleRoot,
        bytes32 newMerkleRoot,
        string[] publicKeyURI,
        string allowListURI
    );

    event DropURIUpdated(address nftContract, string newDropURI);

    event CreatorPayoutAddressUpdated(
        address nftContract,
        address newPayoutAddress
    );

    event AllowedFeeRecipientUpdated(
        address nftContract,
        address feeRecipient,
        bool allowed
    );

    event SignedMintValidationParamsUpdated(
        address nftContract,
        address signer,
        SignedMintValidationParams signedMintValidationParams
    );

    event PayerUpdated(
        address nftContract,
        address payer,
        bool allowed
    );
}