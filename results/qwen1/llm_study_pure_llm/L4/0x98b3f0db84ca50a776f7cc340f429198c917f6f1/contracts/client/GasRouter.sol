// SPDX-License-Identifier: MIT OR Apache-2.0
pragma solidity >=0.8.0;

abstract contract Router {
    address public owner;
    address public hook;

    struct UintToBytes32MapEntry {
        uint256 key;
        bytes32 value;
    }

    struct UintToBytes32Map {
        UintToBytes32MapEntry[] entries;
    }

    UintToBytes32Map internal _routers;

    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    constructor(address _mailbox) {}

    function _Router_quoteDispatch(
        uint32 destinationDomain,
        bytes memory messageBody,
        bytes memory metadata,
        address hookAddress
    ) internal view virtual returns (uint256) {
        return 0;
    }

    function _domainNotFoundError(uint32 domain) internal pure virtual returns (string memory) {
        return "Domain not found";
    }
}

library EnumerableMapExtended {
    using EnumerableMapExtended for EnumerableMapExtended.UintToBytes32Map;

    struct UintToBytes32MapEntry {
        uint256 key;
        bytes32 value;
    }

    struct UintToBytes32Map {
        UintToBytes32MapEntry[] entries;
    }

    function contains(UintToBytes32Map storage map, uint256 key) internal view returns (bool) {
        for (uint256 i = 0; i < map.entries.length; i++) {
            if (map.entries[i].key == key) {
                return true;
            }
        }
        return false;
    }
}

library StandardHookMetadata {
    function overrideGasLimit(uint256 gasLimit) internal pure returns (bytes memory) {
        return abi.encode(gasLimit);
    }
}

abstract contract GasRouter is Router {
    using EnumerableMapExtended for EnumerableMapExtended.UintToBytes32Map;

    event GasSet(uint32 domain, uint256 gas);

    mapping(uint32 => uint256) public destinationGas;

    struct GasRouterConfig {
        uint32 domain;
        uint256 gas;
    }

    constructor(address _mailbox) Router(_mailbox) {}

    function setDestinationGas(
        GasRouterConfig[] calldata gasConfigs
    ) external onlyOwner {
        for (uint256 i = 0; i < gasConfigs.length; i += 1) {
            _setDestinationGas(gasConfigs[i].domain, gasConfigs[i].gas);
        }
    }

    function setDestinationGas(uint32 domain, uint256 gas) external onlyOwner {
        _setDestinationGas(domain, gas);
    }

    function quoteGasPayment(
        uint32 _destinationDomain
    ) public view virtual returns (uint256) {
        return
            _Router_quoteDispatch(
                _destinationDomain,
                "",
                _GasRouter_hookMetadata(_destinationDomain),
                hook
            );
    }

    function _GasRouter_hookMetadata(
        uint32 _destination
    ) internal view returns (bytes memory) {
        return
            StandardHookMetadata.overrideGasLimit(destinationGas[_destination]);
    }

    function _setDestinationGas(uint32 domain, uint256 gas) internal virtual {
        require(
            _routers.contains(uint256(domain)),
            _domainNotFoundError(domain)
        );
        destinationGas[domain] = gas;
        emit GasSet(domain, gas);
    }
}