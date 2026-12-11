// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

struct AllowListData {
    bytes32 merkleRoot;
    string publicKeyURIs;
    string allowListURI;
}

struct MintParams {
    uint256 mintPrice;
    uint256 maxTotalMintableByWallet;
    uint256 startTime;
    uint256 endTime;
    uint256 dropStageIndex;
    uint256 maxTokenSupplyForStage;
    bool restrictFeeRecipients;
}

struct PublicDrop {
    uint256 mintPrice;
    uint256 startTime;
    uint256 endTime;
    uint256 maxTotalMintableByWallet;
    uint16 feeBps;
    bool restrictFeeRecipients;
}

struct TokenGatedDropStage {
    uint256 mintPrice;
    uint256 maxTotalMintableByWallet;
    uint256 startTime;
    uint256 endTime;
    uint256 dropStageIndex;
    uint256 maxTokenSupplyForStage;
    uint16 feeBps;
    bool restrictFeeRecipients;
}

struct TokenGatedMintParams {
    address allowedNftToken;
    uint256[] allowedNftTokenIds;
}

struct SignedMintValidationParams {
    uint256 minMintPrice;
    uint256 maxMaxTotalMintableByWallet;
    uint256 minStartTime;
    uint256 maxEndTime;
    uint256 maxMaxTokenSupplyForStage;
    uint16 minFeeBps;
    uint16 maxFeeBps;
}

contract SeaDropErrorsAndEvents {
    error InvalidSignature();
    error NotAuthorized();
    event DropURIUpdated(address indexed nftContract, string newDropURI);
    event PublicDropUpdated(address indexed nftContract, PublicDrop publicDrop);
    event AllowListUpdated(address indexed nftContract, bytes32 merkleRoot);
    event TokenGatedDropStageUpdated(address indexed nftContract, address indexed allowedNftToken, TokenGatedDropStage dropStage);
    event CreatorPayoutAddressUpdated(address indexed nftContract, address indexed payoutAddress);
    event AllowedFeeRecipientUpdated(address indexed nftContract, address indexed feeRecipient, bool allowed);
    event SignedMintValidationParamsUpdated(address indexed nftContract, address indexed signer, SignedMintValidationParams signedMintValidationParams);
    event PayerUpdated(address indexed nftContract, address indexed payer, bool allowed);
}

interface ISeaDrop {
    function mintPublic(
        address nftContract,
        address feeRecipient,
        address minterIfNotPayer,
        uint256 quantity
    ) external payable;

    function mintAllowList(
        address nftContract,
        address feeRecipient,
        address minterIfNotPayer,
        uint256 quantity,
        MintParams calldata mintParams,
        bytes32[] calldata proof
    ) external payable;

    function mintSigned(
        address nftContract,
        address feeRecipient,
        address minterIfNotPayer,
        uint256 quantity,
        MintParams calldata mintParams,
        uint256 salt,
        bytes calldata signature
    ) external payable;

    function mintAllowedTokenHolder(
        address nftContract,
        address feeRecipient,
        address minterIfNotPayer,
        TokenGatedMintParams calldata mintParams
    ) external payable;

    function updateDropURI(string calldata dropURI) external;

    function updatePublicDrop(PublicDrop calldata publicDrop) external;

    function updateAllowList(AllowListData calldata allowListData) external;

    function updateTokenGatedDrop(
        address allowedNftToken,
        TokenGatedDropStage calldata dropStage
    ) external;

    function updateCreatorPayoutAddress(address payoutAddress) external;

    function updateAllowedFeeRecipient(address feeRecipient, bool allowed) external;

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
        uint256 allowedNftTokenId
    ) external view returns (bool);
}