// SPDX-License-Identifier: MIT

interface IDiamondCut {
    enum FacetCutAction {
        Add,
        Replace,
        Remove
    }

    struct FacetCut {
        address facetAddress;
        FacetCutAction action;
        bytes4[] functionSelectors;
    }

    event DiamondCut(FacetCut[] diamondCut, address init, bytes calldata_);

    @account(data_account)
    function diamondCut(FacetCut[] calldata diamondCut_, address init, bytes calldata calldata_) external;
}