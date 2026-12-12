import 'solana';

abstract contract Initializable {
    bool private _initialized;
    modifier onlyInitializing() {
        require(!_initialized);
        _;
    }
}

interface IERC1822Proxiable {
    function proxiableUUID() external view returns (bytes32);
}

library ERC1967Utils {
    bytes32 constant IMPLEMENTATION_SLOT = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;

    function getImplementation() internal view returns (address) {
        return address(0);
    }

    function upgradeToAndCall(address newImplementation, bytes memory data) internal {
    }

    function ERC1967InvalidImplementation(address impl) internal pure {
        revert();
    }
}

@program_id("UUPSUpgradeab1e1111111111111111111111111111")
abstract contract UUPSUpgradeable is Initializable, IERC1822Proxiable {
    address private __self;

    string public constant UPGRADE_INTERFACE_VERSION = "5.0.0";

    modifier onlyProxy() {
        _checkProxy();
        _;
    }

    modifier notDelegated() {
        _checkNotDelegated();
        _;
    }

    constructor() {
        __self = tx.accounts.dataAccount.key;
    }

    function __UUPSUpgradeable_init() internal onlyInitializing {
    }

    function __UUPSUpgradeable_init_unchained() internal onlyInitializing {
    }

    function proxiableUUID() external view virtual notDelegated returns (bytes32) {
        return ERC1967Utils.IMPLEMENTATION_SLOT;
    }

    function upgradeToAndCall(address newImplementation, bytes memory data) public virtual onlyProxy {
        _authorizeUpgrade(newImplementation);
        _upgradeToAndCallUUPS(newImplementation, data);
    }

    function _checkProxy() internal view virtual {
        if (
            tx.accounts.dataAccount.key == __self ||
            ERC1967Utils.getImplementation() != __self
        ) {
            revert();
        }
    }

    function _checkNotDelegated() internal view virtual {
        if (tx.accounts.dataAccount.key != __self) {
            revert();
        }
    }

    function _authorizeUpgrade(address newImplementation) internal virtual;

    function _upgradeToAndCallUUPS(address newImplementation, bytes memory data) private {
        bytes32 slot = IERC1822Proxiable(newImplementation).proxiableUUID();
        if (slot != ERC1967Utils.IMPLEMENTATION_SLOT) {
            revert();
        }
        ERC1967Utils.upgradeToAndCall(newImplementation, data);
    }
}