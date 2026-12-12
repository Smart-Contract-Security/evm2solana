//SPDX-License-Identifier: CC-BY-NC-ND-4.0

interface ITermController {
    function termContractsPaused() external returns (bool);
}

abstract contract TermContractsPausable {

    modifier whileTermContractsNotPaused(address controller) {
        require(!ITermController(controller).termContractsPaused());
        _;
    }

}