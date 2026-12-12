library LibDiamond {
    bytes32 internal constant DIAMOND_STORAGE_POSITION = keccak256("ace.contracts.diamond.storage");

    struct FacetAddressAndPosition {
        address facetAddress;
        uint64 selectorPosition;
    }

    struct FacetFunctionSelectors {
        bytes4[] selectors;
        uint64 facetAddressPosition;
    }

    struct DiamondStorage {
        address contractOwner;
        mapping(bytes4 => FacetAddressAndPosition) selectorToFacetAndPosition;
        mapping(address => FacetFunctionSelectors) facetFunctionSelectors;
        address[] facetAddresses;
    }

    event DiamondCut(address init, bytes calldata_);

    function diamondStorage() internal pure returns (DiamondStorage storage ds) {
        bytes32 position = DIAMOND_STORAGE_POSITION;
        assembly {
            ds.slot := position
        }
    }

    function setContractOwner(address newOwner) internal {
        diamondStorage().contractOwner = newOwner;
    }

    function enforceIsContractOwner(address sender) internal view {
        require(sender == diamondStorage().contractOwner, "NotContractOwner");
    }

    function diamondCut(address init, bytes memory calldata_) internal {
        emit DiamondCut(init, calldata_);
        initializeDiamondCut(init, calldata_);
    }

    function addFunctions(address facetAddress, bytes4[] memory selectors) internal {
        require(selectors.length > 0 && facetAddress != address(0), "InvalidFacetCut");
        enforceHasContractCode(facetAddress);

        DiamondStorage storage ds = diamondStorage();
        uint64 selectorPosition = uint64(ds.facetFunctionSelectors[facetAddress].selectors.length);
        if (selectorPosition == 0) {
            ds.facetFunctionSelectors[facetAddress].facetAddressPosition = uint64(ds.facetAddresses.length);
            ds.facetAddresses.push(facetAddress);
        }

        for (uint64 i = 0; i < selectors.length; i++) {
            bytes4 selector = selectors[i];
            require(ds.selectorToFacetAndPosition[selector].facetAddress == address(0), "FunctionAlreadyExists");
            ds.facetFunctionSelectors[facetAddress].selectors.push(selector);
            ds.selectorToFacetAndPosition[selector] = FacetAddressAndPosition(facetAddress, selectorPosition);
            selectorPosition++;
        }
    }

    function replaceFunctions(address facetAddress, bytes4[] memory selectors) internal {
        require(selectors.length > 0 && facetAddress != address(0), "InvalidFacetCut");
        enforceHasContractCode(facetAddress);

        DiamondStorage storage ds = diamondStorage();
        uint64 selectorPosition = uint64(ds.facetFunctionSelectors[facetAddress].selectors.length);
        if (selectorPosition == 0) {
            ds.facetFunctionSelectors[facetAddress].facetAddressPosition = uint64(ds.facetAddresses.length);
            ds.facetAddresses.push(facetAddress);
        }

        for (uint64 i = 0; i < selectors.length; i++) {
            bytes4 selector = selectors[i];
            address oldFacetAddress = ds.selectorToFacetAndPosition[selector].facetAddress;
            require(oldFacetAddress != facetAddress, "CannotReplaceFunctionWithSameFacet");
            removeFunction(ds, oldFacetAddress, selector);
            ds.facetFunctionSelectors[facetAddress].selectors.push(selector);
            ds.selectorToFacetAndPosition[selector] = FacetAddressAndPosition(facetAddress, selectorPosition);
            selectorPosition++;
        }
    }

    function removeFunctions(address facetAddress, bytes4[] memory selectors) internal {
        require(selectors.length > 0 || facetAddress == address(0), "InvalidFacetCut");

        DiamondStorage storage ds = diamondStorage();
        for (uint64 i = 0; i < selectors.length; i++) {
            bytes4 selector = selectors[i];
            address oldFacetAddress = ds.selectorToFacetAndPosition[selector].facetAddress;
            removeFunction(ds, oldFacetAddress, selector);
        }
    }

    function removeFunction(DiamondStorage storage ds, address facetAddress, bytes4 selector) internal {
        require(facetAddress != address(0), "FunctionDoesNotExist");
        require(facetAddress != tx.accounts.dataAccount.key, "CannotRemoveImmutableFunction");

        uint64 selectorPosition = ds.selectorToFacetAndPosition[selector].selectorPosition;
        uint64 lastSelectorPosition = uint64(ds.facetFunctionSelectors[facetAddress].selectors.length - 1);
        if (selectorPosition != lastSelectorPosition) {
            bytes4 lastSelector = ds.facetFunctionSelectors[facetAddress].selectors[lastSelectorPosition];
            ds.facetFunctionSelectors[facetAddress].selectors[selectorPosition] = lastSelector;
            ds.selectorToFacetAndPosition[lastSelector].selectorPosition = selectorPosition;
        }

        ds.facetFunctionSelectors[facetAddress].selectors.pop();
        delete ds.selectorToFacetAndPosition[selector];

        if (lastSelectorPosition == 0) {
            uint64 lastFacetAddressPosition = uint64(ds.facetAddresses.length - 1);
            uint64 facetAddressPosition = ds.facetFunctionSelectors[facetAddress].facetAddressPosition;
            if (facetAddressPosition != lastFacetAddressPosition) {
                address lastFacetAddress = ds.facetAddresses[lastFacetAddressPosition];
                ds.facetAddresses[facetAddressPosition] = lastFacetAddress;
                ds.facetFunctionSelectors[lastFacetAddress].facetAddressPosition = facetAddressPosition;
            }
            ds.facetAddresses.pop();
            delete ds.facetFunctionSelectors[facetAddress].facetAddressPosition;
        }
    }

    function initializeDiamondCut(address init, bytes memory calldata_) internal {
        if (init == address(0)) {
            return;
        }
        enforceHasContractCode(init);
    }

    function enforceHasContractCode(address contractAddress) internal view {
        // On Solana, program accounts always have code.
        // extcodesize is not available, so we skip the check.
    }
}