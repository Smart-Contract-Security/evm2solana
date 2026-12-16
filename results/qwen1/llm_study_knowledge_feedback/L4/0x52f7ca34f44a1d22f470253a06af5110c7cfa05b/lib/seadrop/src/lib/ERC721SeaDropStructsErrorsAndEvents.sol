// SPDX-License-Identifier: MIT

struct PublicDrop {
    uint64 mintPrice;
    uint64 startTime;
    uint64 endTime;
    uint16 maxTotalMintableByWallet;
    uint16 feeBps;
    bool restrictFeeRecipients;
}

struct AllowListData {
    address[] allowedAddresses;
    bytes32 merkleRoot;
    string publicKeyURI;
    string allowListURI;
}

struct TokenGatedDropStage {
    uint64 mintPrice;
    uint16 maxTotalMintableByWallet;
    uint64 startTime;
    uint64 endTime;
    uint16 dropStageIndex;
    uint64 maxTokenSupplyForStage;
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

interface ERC721SeaDropStructsErrorsAndEvents {
  event SeaDropTokenDeployed();

  struct MultiConfigureStruct {
    uint64 maxSupply;
    string baseURI;
    string contractURI;
    address seaDropImpl;
    PublicDrop publicDrop;
    string dropURI;
    AllowListData allowListData;
    address creatorPayoutAddress;
    bytes32 provenanceHash;

    address[] allowedFeeRecipients;
    address[] disallowedFeeRecipients;

    address[] allowedPayers;
    address[] disallowedPayers;

    // Token-gated
    address[] tokenGatedAllowedNftTokens;
    TokenGatedDropStage[] tokenGatedDropStages;
    address[] disallowedTokenGatedAllowedNftTokens;

    // Server-signed
    address[] signers;
    SignedMintValidationParams[] signedMintValidationParams;
    address[] disallowedSigners;
  }
}