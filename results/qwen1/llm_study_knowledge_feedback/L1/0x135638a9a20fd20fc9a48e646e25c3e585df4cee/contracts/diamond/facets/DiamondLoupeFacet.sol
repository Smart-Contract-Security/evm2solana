contract DiamondLoupeFacet {
    struct FacetFunctionSelectors {
        bytes4[] selectors;
        uint64 facetAddressPosition;
    }

    struct FacetAddressAndPosition {
        address facetAddress;
        uint64 functionSelectorPosition;
    }

    struct DiamondStorage {
        mapping(bytes4 => FacetAddressAndPosition) selectorToFacetAndPosition;
        mapping(address => FacetFunctionSelectors) facetFunctionSelectors;
        address[] facetAddresses;
    }

    struct Facet {
        address facetAddress;
        bytes4[] functionSelectors;
    }

    function diamondStorage() internal pure returns (DiamondStorage storage ds) {
        bytes32 position = keccak256("diamond.standard.diamond.storage");
        assembly {
            ds.slot := position
        }
    }

    function facets() external view returns (Facet[] memory facets_) {
        DiamondStorage storage ds = diamondStorage();
        facets_ = new Facet[](ds.facetAddresses.length);
        for (uint64 i = 0; i < ds.facetAddresses.length; i++) {
            address facet = ds.facetAddresses[i];
            facets_[i] = Facet(facet, ds.facetFunctionSelectors[facet].selectors);
        }
    }

    function facetFunctionSelectors(address facet) external view returns (bytes4[] memory selectors) {
        selectors = diamondStorage().facetFunctionSelectors[facet].selectors;
    }

    function facetAddresses() external view returns (address[] memory facetAddresses_) {
        facetAddresses_ = diamondStorage().facetAddresses;
    }

    function facetAddress(bytes4 selector) external view returns (address facetAddress_) {
        facetAddress_ = diamondStorage().selectorToFacetAndPosition[selector].facetAddress;
    }
}