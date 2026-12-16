// SPDX-License-Identifier: MIT
pragma solidity 0.8.17;

interface ERC721SeaDropStructsErrorsAndEvents {
  /**
   * @notice Revert with an error if mint exceeds the max supply.
   */
  error MintQuantityExceedsMaxSupply(uint256 total, uint256 maxSupply);

  /**
   * @notice Revert with an error if the number of token gated 
   *         allowedNftTokens doesn't match the length of supplied
   *         drop stages.
   */
  error TokenGatedMismatch();

  /**
   *  @notice Revert with an error if the number of signers doesn't match
   *          the length of supplied signedMintValidationParams
   */
  error SignersMismatch();

  /**
   * @notice An event to signify that a SeaDrop token contract was deployed.
   */
  event SeaDropTokenDeployed();

  /**
   * @notice A struct to configure multiple contract options at a time.
   */
  struct MultiConfigureStruct {
    uint256 maxSupply;
    string baseURI;
    string contractURI;
    address seaDropImpl;
    bytes32 publicDropMerkleRoot;
    uint256 publicDropMintPrice;
    uint256 publicDropMaxTotalMintableByWallet;
    uint256 publicDropStartTime;
    uint256 publicDropEndTime;
    uint256 publicDropFeeBps;
    bool publicDropRestrictFeeRecipients;
    string dropURI;
    bytes32 allowListMerkleRoot;
    bytes32 allowListMerkleTreeDepth;
    address allowListSigner;
    address creatorPayoutAddress;
    bytes32 provenanceHash;

    address[] allowedFeeRecipients;
    address[] disallowedFeeRecipients;

    address[] allowedPayers;
    address[] disallowedPayers;

    // Token-gated
    address[] tokenGatedAllowedNftTokens;
    uint256[] tokenGatedDropStageMintPrice;
    uint256[] tokenGatedDropStageMaxTotalMintableByWallet;
    uint256[] tokenGatedDropStageStartTime;
    uint256[] tokenGatedDropStageEndTime;
    uint256[] tokenGatedDropStageFeeBps;
    bool[] tokenGatedDropStageRestrictFeeRecipients;
    address[] disallowedTokenGatedAllowedNftTokens;

    // Server-signed
    address[] signers;
    uint256[] signedMintValidationParamsMinMaxTotalMintableByWallet;
    bool[] signedMintValidationParamsIsPresigned;
    address[] disallowedSigners;
  }
}