// SPDX-License-Identifier: MIT
pragma solidity 0.8.17;

struct PublicDrop {
    uint8 mintPrice;
    uint16 maxTotalMintableByWallet;
    uint16 startTime;
    uint16 endTime;
    uint8 dropStageIndex;
    uint32 feeBps;
    bool restrictFeeRecipients;
}

struct AllowListData {
    address[] merkleRoots;
    string publicKeyURIs;
    string allowListURI;
}

struct TokenGatedDropStage {
    uint256 mintPrice;
    uint256 maxTotalMintableByWallet;
    uint256 startTime;
    uint256 endTime;
    uint256 dropStageIndex;
    uint256 maxTokenSupplyForStage;
    uint256 feeBps;
    bool restrictFeeRecipients;
}

struct SignedMintValidationParams {
    uint8 minMintPrice;
    uint24 maxMaxTotalMintableByWallet;
    uint56 minStartTime;
    uint56 maxEndTime;
    uint56 maxMaxTokenSupplyForStage;
    uint16 minFeeBps;
    uint16 maxFeeBps;
}

interface ERC721SeaDropStructsErrorsAndEvents {
  error MintQuantityExceedsMaxSupply(uint256 total, uint256 maxSupply);

  error TokenGatedMismatch();

  error SignersMismatch();

  event SeaDropTokenDeployed();

  struct MultiConfigureStruct {
    uint256 maxSupply;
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

    address[] tokenGatedAllowedNftTokens;
    TokenGatedDropStage[] tokenGatedDropStages;
    address[] disallowedTokenGatedAllowedNftTokens;

    address[] signers;
    SignedMintValidationParams[] signedMintValidationParams;
    address[] disallowedSigners;
  }
}