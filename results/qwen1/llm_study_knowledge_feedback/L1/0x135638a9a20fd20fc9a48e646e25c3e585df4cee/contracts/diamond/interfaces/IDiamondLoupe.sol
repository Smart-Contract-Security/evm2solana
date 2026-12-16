// SPDX-License-Identifier: MIT

interface IDiamondLoupe {
    struct Facet {
        address facetAddress;
        bytes4[] functionSelectors;
    }

    @account(data)
    function facets() external view returns (Facet[] memory facets_);

    @account(data)
    function facetFunctionSelectors(address facet) external view returns (bytes4[] memory selectors);

    @account(data)
    function facetAddresses() external view returns (address[] memory facetAddresses_);

    @account(data)
    function facetAddress(bytes4 selector) external view returns (address facetAddress_);
}