// SPDX-License-Identifier: MIT

import {
    AllowListData,
    PublicDrop,
    TokenGatedDropStage,
    SignedMintValidationParams
} from "./lib/SeaDropStructs.sol";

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
    address[] tokenGatedAllowedNftTokens;
    TokenGatedDropStage[] tokenGatedDropStages;
    address[] disallowedTokenGatedAllowedNftTokens;
    address[] signers;
    SignedMintValidationParams[] signedMintValidationParams;
    address[] disallowedSigners;
}

interface IERC165 {
    @account(data)
    function supportsInterface(bytes8 interfaceId) external view returns (bool);
}

interface INonFungibleSeaDropToken is IERC165 {
    @account(data)
    function updateAllowedSeaDrop(address[] calldata allowedSeaDrop) external;
    @mutableSigner(seaDrop)
    function mintSeaDrop(address minter, uint64 quantity) external;
    @account(seaDropImpl)
    function updatePublicDrop(address seaDropImpl, PublicDrop calldata publicDrop) external;
    @account(seaDropImpl)
    function updateAllowList(address seaDropImpl, AllowListData calldata allowListData) external;
    @account(seaDropImpl)
    function updateTokenGatedDrop(address seaDropImpl, address allowedNftToken, TokenGatedDropStage calldata dropStage) external;
    @account(seaDropImpl)
    function updateDropURI(address seaDropImpl, string calldata dropURI) external;
    @account(seaDropImpl)
    function updateSignedMintValidationParams(address seaDropImpl, address signer, SignedMintValidationParams memory signedMintValidationParams) external;
    @account(seaDropImpl)
    function updatePayer(address seaDropImpl, address payer, bool allowed) external;
    @account(data)
    function getMintStats(address minter) external view returns (uint64 minterNumMinted, uint64 currentTotalSupply, uint64 maxSupplyVal);
}

interface ISeaDrop {
    @account(nftContract)
    function updatePublicDrop(address nftContract, PublicDrop calldata publicDrop) external;
    @account(nftContract)
    function updateAllowList(address nftContract, AllowListData calldata allowListData) external;
    @account(nftContract)
    function updateTokenGatedDrop(address nftContract, address allowedNftToken, TokenGatedDropStage calldata dropStage) external;
    @account(nftContract)
    function updateDropURI(address nftContract, string calldata dropURI) external;
    @account(nftContract)
    function updateCreatorPayoutAddress(address nftContract, address payoutAddress) external;
    @account(nftContract)
    function updateAllowedFeeRecipient(address nftContract, address feeRecipient, bool allowed) external;
    @account(nftContract)
    function updateSignedMintValidationParams(address nftContract, address signer, SignedMintValidationParams memory signedMintValidationParams) external;
    @account(nftContract)
    function updatePayer(address nftContract, address payer, bool allowed) external;
}

interface ISeaDropTokenContractMetadata is IERC165 {}

contract ERC721ContractMetadata is IERC165 {
    string internal _name;
    string internal _symbol;
    uint64 internal _maxSupply;
    mapping(address => uint64) internal _numberMintedMap;
    uint64 internal _totalMintedCount;
    mapping(uint64 => bool) internal _tokenExists;
    address internal _owner;
    string internal _baseTokenURI;
    string internal _contractTokenURI;
    bytes32 internal _provenanceHashValue;

    @payer(payer)
    @space(4096)
    constructor(string memory name_, string memory symbol_) {
        _name = name_;
        _symbol = symbol_;
        _owner = tx.accounts.data.key;
    }

    modifier onlyOwner() {
        require(tx.accounts.data.key == _owner, "NotOwner");
        _;
    }

    function maxSupply() public view virtual returns (uint64) {
        return _maxSupply;
    }

    function setMaxSupply(uint64 max) public virtual onlyOwner {
        _maxSupply = max;
    }

    function setBaseURI(string memory uri) public virtual onlyOwner {
        _baseTokenURI = uri;
    }

    function setContractURI(string memory uri) public virtual onlyOwner {
        _contractTokenURI = uri;
    }

    function setProvenanceHash(bytes32 hash) public virtual onlyOwner {
        _provenanceHashValue = hash;
    }

    function _baseURI() internal view virtual returns (string memory) {
        return _baseTokenURI;
    }

    function _toString(uint64 value) internal pure virtual returns (string memory) {
        if (value == 0) return "0";
        uint64 temp = value;
        uint64 digits;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(digits);
        while (value != 0) {
            digits -= 1;
            buffer[digits] = bytes1(uint8(48 + uint64(value % 10)));
            value /= 10;
        }
        return string(buffer);
    }

    function _safeMint(address to, uint64 quantity) internal virtual {
        for (uint64 i = 0; i < quantity; i++) {
            uint64 tokenId = _totalMintedCount + 1;
            _tokenExists[tokenId] = true;
            _totalMintedCount++;
        }
        _numberMintedMap[to] += quantity;
    }

    function _burn(uint64 tokenId, bool) internal virtual {
        require(_tokenExists[tokenId], "TokenDoesNotExist");
        _tokenExists[tokenId] = false;
    }

    function _exists(uint64 tokenId) internal view virtual returns (bool) {
        return _tokenExists[tokenId];
    }

    function _totalMinted() internal view virtual returns (uint64) {
        return _totalMintedCount;
    }

    function _numberMinted(address minter) internal view virtual returns (uint64) {
        return _numberMintedMap[minter];
    }

    function _onlyOwnerOrSelf() internal view virtual {
        require(tx.accounts.data.key == _owner, "OnlyOwnerOrSelf");
    }

    function _cast(bool b) internal pure returns (uint64) {
        return b ? 1 : 0;
    }

    @account(data)
    function supportsInterface(bytes8 interfaceId) public view virtual override returns (bool) {
        return interfaceId == type(IERC165).interfaceId;
    }
}

event SeaDropTokenDeployed();
event AllowedSeaDropUpdated(address[] allowedSeaDrop);

@program_id("ERc721SeaDropProgram1dXXXXXXXXXXXXXXXXXXXXX")
contract ERC721SeaDrop is
    ERC721ContractMetadata,
    INonFungibleSeaDropToken
{
    /// @notice Track the allowed SeaDrop addresses.
    mapping(address => bool) internal _allowedSeaDrop;

    /// @notice Track the enumerated allowed SeaDrop addresses.
    address[] internal _enumeratedAllowedSeaDrop;

    bool private _reentrancyLocked;

    modifier nonReentrant() {
        require(!_reentrancyLocked, "Reentrancy");
        _reentrancyLocked = true;
        _;
        _reentrancyLocked = false;
    }

    /**
     * @dev Reverts if not an allowed SeaDrop contract.
     *
     * @param seaDrop The SeaDrop address to check if allowed.
     */
    function _onlyAllowedSeaDrop(address seaDrop) internal view {
        require(_allowedSeaDrop[seaDrop] == true, "OnlyAllowedSeaDrop");
    }

    /**
     * @notice Deploy the token contract with its name, symbol,
     *         and allowed SeaDrop addresses.
     */
    @payer(payer)
    @space(4096)
    constructor(
        string memory name,
        string memory symbol,
        address[] memory allowedSeaDrop
    ) ERC721ContractMetadata(name, symbol) {
        // Put the length on the stack for more efficient access.
        uint64 allowedSeaDropLength = uint64(allowedSeaDrop.length);

        // Set the mapping for allowed SeaDrop contracts.
        for (uint64 i = 0; i < allowedSeaDropLength; ) {
            _allowedSeaDrop[allowedSeaDrop[i]] = true;
            unchecked {
                ++i;
            }
        }

        // Set the enumeration.
        _enumeratedAllowedSeaDrop = allowedSeaDrop;

        // Emit an event noting the contract deployment.
        emit SeaDropTokenDeployed();
    }

    /**
     * @notice Update the allowed SeaDrop contracts.
     *         Only the owner can use this function.
     *
     * @param allowedSeaDrop The allowed SeaDrop addresses.
     */
    @account(data)
    function updateAllowedSeaDrop(address[] calldata allowedSeaDrop)
        external
        virtual
        override
        onlyOwner
    {
        _updateAllowedSeaDrop(allowedSeaDrop);
    }

    /**
     * @notice Internal function to update the allowed SeaDrop contracts.
     *
     * @param allowedSeaDrop The allowed SeaDrop addresses.
     */
    function _updateAllowedSeaDrop(address[] calldata allowedSeaDrop) internal {
        // Put the length on the stack for more efficient access.
        uint64 enumeratedAllowedSeaDropLength = uint64(_enumeratedAllowedSeaDrop.length);
        uint64 allowedSeaDropLength = uint64(allowedSeaDrop.length);

        // Reset the old mapping.
        for (uint64 i = 0; i < enumeratedAllowedSeaDropLength; ) {
            _allowedSeaDrop[_enumeratedAllowedSeaDrop[i]] = false;
            unchecked {
                ++i;
            }
        }

        // Set the new mapping for allowed SeaDrop contracts.
        for (uint64 i = 0; i < allowedSeaDropLength; ) {
            _allowedSeaDrop[allowedSeaDrop[i]] = true;
            unchecked {
                ++i;
            }
        }

        // Set the enumeration.
        _enumeratedAllowedSeaDrop = allowedSeaDrop;

        // Emit an event for the update.
        emit AllowedSeaDropUpdated(allowedSeaDrop);
    }

    /**
     * @notice Burns `tokenId`. The caller must own `tokenId` or be an
     *         approved operator.
     *
     * @param tokenId The token id to burn.
     */
    @account(data)
    function burn(uint64 tokenId) external {
        _burn(tokenId, true);
    }

    /**
     * @dev Overrides the `_startTokenId` function from ERC721A
     *      to start at token id `1`.
     */
    function _startTokenId() internal view virtual returns (uint64) {
        return 1;
    }

    /**
     * @dev Overrides the `tokenURI()` function from ERC721A
     *      to return just the base URI if it is implied to not be a directory.
     */
    @account(data)
    function tokenURI(uint64 tokenId)
        public
        view
        virtual
        returns (string memory)
    {
        require(_exists(tokenId), "URIQueryForNonexistentToken");

        string memory baseURI = _baseURI();

        // Exit early if the baseURI is empty.
        if (bytes(baseURI).length == 0) {
            return "";
        }

        // Check if the last character in baseURI is a slash.
        if (bytes(baseURI)[bytes(baseURI).length - 1] != bytes("/")[0]) {
            return baseURI;
        }

        return string(abi.encodePacked(baseURI, _toString(tokenId)));
    }

    /**
     * @notice Mint tokens, restricted to the SeaDrop contract.
     *
     * @param minter   The address to mint to.
     * @param quantity The number of tokens to mint.
     */
    @mutableSigner(seaDrop)
    function mintSeaDrop(address minter, uint64 quantity)
        external
        virtual
        override
        nonReentrant
    {
        // Ensure the SeaDrop is allowed.
        _onlyAllowedSeaDrop(tx.accounts.seaDrop.key);

        // Extra safety check to ensure the max supply is not exceeded.
        require(_totalMinted() + quantity <= maxSupply(), "MintQuantityExceedsMaxSupply");

        // Mint the quantity of tokens to the minter.
        _safeMint(minter, quantity);
    }

    /**
     * @notice Update the public drop data for this nft contract on SeaDrop.
     *         Only the owner can use this function.
     *
     * @param seaDropImpl The allowed SeaDrop contract.
     * @param publicDrop  The public drop data.
     */
    @account(seaDropImpl)
    function updatePublicDrop(
        address seaDropImpl,
        PublicDrop calldata publicDrop
    ) external virtual override {
        // Ensure the sender is only the owner or contract itself.
        _onlyOwnerOrSelf();

        // Ensure the SeaDrop is allowed.
        _onlyAllowedSeaDrop(seaDropImpl);

        // Update the public drop data on SeaDrop.
        ISeaDrop(seaDropImpl).updatePublicDrop(tx.accounts.data.key, publicDrop);
    }

    /**
     * @notice Update the allow list data for this nft contract on SeaDrop.
     *         Only the owner can use this function.
     *
     * @param seaDropImpl   The allowed SeaDrop contract.
     * @param allowListData The allow list data.
     */
    @account(seaDropImpl)
    function updateAllowList(
        address seaDropImpl,
        AllowListData calldata allowListData
    ) external virtual override {
        // Ensure the sender is only the owner or contract itself.
        _onlyOwnerOrSelf();

        // Ensure the SeaDrop is allowed.
        _onlyAllowedSeaDrop(seaDropImpl);

        // Update the allow list on SeaDrop.
        ISeaDrop(seaDropImpl).updateAllowList(tx.accounts.data.key, allowListData);
    }

    /**
     * @notice Update the token gated drop stage data for this nft contract
     *         on SeaDrop.
     *         Only the owner can use this function.
     *
     * @param seaDropImpl     The allowed SeaDrop contract.
     * @param allowedNftToken The allowed nft token.
     * @param dropStage       The token gated drop stage data.
     */
    @account(seaDropImpl)
    function updateTokenGatedDrop(
        address seaDropImpl,
        address allowedNftToken,
        TokenGatedDropStage calldata dropStage
    ) external virtual override {
        // Ensure the sender is only the owner or contract itself.
        _onlyOwnerOrSelf();

        // Ensure the SeaDrop is allowed.
        _onlyAllowedSeaDrop(seaDropImpl);

        // Update the token gated drop stage.
        ISeaDrop(seaDropImpl).updateTokenGatedDrop(tx.accounts.data.key, allowedNftToken, dropStage);
    }

    /**
     * @notice Update the drop URI for this nft contract on SeaDrop.
     *         Only the owner can use this function.
     *
     * @param seaDropImpl The allowed SeaDrop contract.
     * @param dropURI     The new drop URI.
     */
    @account(seaDropImpl)
    function updateDropURI(address seaDropImpl, string calldata dropURI)
        external
        virtual
        override
    {
        // Ensure the sender is only the owner or contract itself.
        _onlyOwnerOrSelf();

        // Ensure the SeaDrop is allowed.
        _onlyAllowedSeaDrop(seaDropImpl);

        // Update the drop URI.
        ISeaDrop(seaDropImpl).updateDropURI(tx.accounts.data.key, dropURI);
    }

    /**
     * @notice Update the creator payout address for this nft contract on
     *         SeaDrop.
     *         Only the owner can set the creator payout address.
     *
     * @param seaDropImpl   The allowed SeaDrop contract.
     * @param payoutAddress The new payout address.
     */
    @account(seaDropImpl)
    function updateCreatorPayoutAddress(
        address seaDropImpl,
        address payoutAddress
    ) external {
        // Ensure the sender is only the owner or contract itself.
        _onlyOwnerOrSelf();

        // Ensure the SeaDrop is allowed.
        _onlyAllowedSeaDrop(seaDropImpl);

        // Update the creator payout address.
        ISeaDrop(seaDropImpl).updateCreatorPayoutAddress(tx.accounts.data.key, payoutAddress);
    }

    /**
     * @notice Update the allowed fee recipient for this nft contract
     *         on SeaDrop.
     *         Only the owner can set the allowed fee recipient.
     *
     * @param seaDropImpl  The allowed SeaDrop contract.
     * @param feeRecipient The new fee recipient.
     * @param allowed      If the fee recipient is allowed.
     */
    @account(seaDropImpl)
    function updateAllowedFeeRecipient(
        address seaDropImpl,
        address feeRecipient,
        bool allowed
    ) external virtual {
        // Ensure the sender is only the owner or contract itself.
        _onlyOwnerOrSelf();

        // Ensure the SeaDrop is allowed.
        _onlyAllowedSeaDrop(seaDropImpl);

        // Update the allowed fee recipient.
        ISeaDrop(seaDropImpl).updateAllowedFeeRecipient(tx.accounts.data.key, feeRecipient, allowed);
    }

    /**
     * @notice Update the server-side signers for this nft contract
     *         on SeaDrop.
     *         Only the owner can use this function.
     *
     * @param seaDropImpl                The allowed SeaDrop contract.
     * @param signer                     The signer to update.
     * @param signedMintValidationParams Minimum and maximum parameters to
     *                                   enforce for signed mints.
     */
    @account(seaDropImpl)
    function updateSignedMintValidationParams(
        address seaDropImpl,
        address signer,
        SignedMintValidationParams memory signedMintValidationParams
    ) external virtual override {
        // Ensure the sender is only the owner or contract itself.
        _onlyOwnerOrSelf();

        // Ensure the SeaDrop is allowed.
        _onlyAllowedSeaDrop(seaDropImpl);

        // Update the signer.
        ISeaDrop(seaDropImpl).updateSignedMintValidationParams(
            tx.accounts.data.key,
            signer,
            signedMintValidationParams
        );
    }

    /**
     * @notice Update the allowed payers for this nft contract on SeaDrop.
     *         Only the owner can use this function.
     *
     * @param seaDropImpl The allowed SeaDrop contract.
     * @param payer       The payer to update.
     * @param allowed     Whether the payer is allowed.
     */
    @account(seaDropImpl)
    function updatePayer(
        address seaDropImpl,
        address payer,
        bool allowed
    ) external virtual override {
        // Ensure the sender is only the owner or contract itself.
        _onlyOwnerOrSelf();

        // Ensure the SeaDrop is allowed.
        _onlyAllowedSeaDrop(seaDropImpl);

        // Update the payer.
        ISeaDrop(seaDropImpl).updatePayer(tx.accounts.data.key, payer, allowed);
    }

    /**
     * @notice Returns a set of mint stats for the address.
     *         This assists SeaDrop in enforcing maxSupply,
     *         maxTotalMintableByWallet, and maxTokenSupplyForStage checks.
     *
     * @param minter The minter address.
     */
    @account(data)
    function getMintStats(address minter)
        external
        view
        override
        returns (
            uint64 minterNumMinted,
            uint64 currentTotalSupply,
            uint64 maxSupplyVal
        )
    {
        minterNumMinted = _numberMinted(minter);
        currentTotalSupply = _totalMinted();
        maxSupplyVal = _maxSupply;
    }

    /**
     * @notice Returns whether the interface is supported.
     *
     * @param interfaceId The interface id to check against.
     */
    @account(data)
    function supportsInterface(bytes8 interfaceId)
        public
        view
        virtual
        override(IERC165, ERC721ContractMetadata)
        returns (bool)
    {
        return
            interfaceId == type(INonFungibleSeaDropToken).interfaceId ||
            interfaceId == type(ISeaDropTokenContractMetadata).interfaceId ||
            super.supportsInterface(interfaceId);
    }

    /**
     * @notice Configure multiple properties at a time.
     *
     * @param config The configuration struct.
     */
    @account(seaDropImpl)
    function multiConfigure(MultiConfigureStruct calldata config)
        external
        onlyOwner
    {
        if (config.maxSupply > 0) {
            setMaxSupply(config.maxSupply);
        }
        if (bytes(config.baseURI).length != 0) {
            setBaseURI(config.baseURI);
        }
        if (bytes(config.contractURI).length != 0) {
            setContractURI(config.contractURI);
        }
        if (
            _cast(config.publicDrop.startTime != 0) |
                _cast(config.publicDrop.endTime != 0) ==
            1
        ) {
            this.updatePublicDrop(tx.accounts.seaDropImpl.key, config.publicDrop);
        }
        if (bytes(config.dropURI).length != 0) {
            this.updateDropURI(tx.accounts.seaDropImpl.key, config.dropURI);
        }
        if (config.allowListData.merkleRoot != bytes32(0)) {
            this.updateAllowList(tx.accounts.seaDropImpl.key, config.allowListData);
        }
        if (config.creatorPayoutAddress != address(0)) {
            this.updateCreatorPayoutAddress(
                tx.accounts.seaDropImpl.key,
                config.creatorPayoutAddress
            );
        }
        if (config.provenanceHash != bytes32(0)) {
            setProvenanceHash(config.provenanceHash);
        }
        if (config.allowedFeeRecipients.length > 0) {
            for (uint64 i = 0; i < config.allowedFeeRecipients.length; ) {
                this.updateAllowedFeeRecipient(
                    tx.accounts.seaDropImpl.key,
                    config.allowedFeeRecipients[i],
                    true
                );
                unchecked {
                    ++i;
                }
            }
        }
        if (config.disallowedFeeRecipients.length > 0) {
            for (uint64 i = 0; i < config.disallowedFeeRecipients.length; ) {
                this.updateAllowedFeeRecipient(
                    tx.accounts.seaDropImpl.key,
                    config.disallowedFeeRecipients[i],
                    false
                );
                unchecked {
                    ++i;
                }
            }
        }
        if (config.allowedPayers.length > 0) {
            for (uint64 i = 0; i < config.allowedPayers.length; ) {
                this.updatePayer(
                    tx.accounts.seaDropImpl.key,
                    config.allowedPayers[i],
                    true
                );
                unchecked {
                    ++i;
                }
            }
        }
        if (config.disallowedPayers.length > 0) {
            for (uint64 i = 0; i < config.disallowedPayers.length; ) {
                this.updatePayer(
                    tx.accounts.seaDropImpl.key,
                    config.disallowedPayers[i],
                    false
                );
                unchecked {
                    ++i;
                }
            }
        }
        if (config.tokenGatedDropStages.length > 0) {
            require(
                config.tokenGatedDropStages.length ==
                config.tokenGatedAllowedNftTokens.length,
                "TokenGatedMismatch"
            );
            for (uint64 i = 0; i < config.tokenGatedDropStages.length; ) {
                this.updateTokenGatedDrop(
                    tx.accounts.seaDropImpl.key,
                    config.tokenGatedAllowedNftTokens[i],
                    config.tokenGatedDropStages[i]
                );
                unchecked {
                    ++i;
                }
            }
        }
        if (config.disallowedTokenGatedAllowedNftTokens.length > 0) {
            for (
                uint64 i = 0;
                i < config.disallowedTokenGatedAllowedNftTokens.length;

            ) {
                TokenGatedDropStage memory emptyStage;
                this.updateTokenGatedDrop(
                    tx.accounts.seaDropImpl.key,
                    config.disallowedTokenGatedAllowedNftTokens[i],
                    emptyStage
                );
                unchecked {
                    ++i;
                }
            }
        }
        if (config.signedMintValidationParams.length > 0) {
            require(
                config.signedMintValidationParams.length ==
                config.signers.length,
                "SignersMismatch"
            );
            for (
                uint64 i = 0;
                i < config.signedMintValidationParams.length;

            ) {
                this.updateSignedMintValidationParams(
                    tx.accounts.seaDropImpl.key,
                    config.signers[i],
                    config.signedMintValidationParams[i]
                );
                unchecked {
                    ++i;
                }
            }
        }
        if (config.disallowedSigners.length > 0) {
            for (uint64 i = 0; i < config.disallowedSigners.length; ) {
                SignedMintValidationParams memory emptyParams;
                this.updateSignedMintValidationParams(
                    tx.accounts.seaDropImpl.key,
                    config.disallowedSigners[i],
                    emptyParams
                );
                unchecked {
                    ++i;
                }
            }
        }
    }
}