// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

/**
 * @dev This is a base contract to aid in writing upgradeable contracts, or any kind of contract that will be deployed
 * behind a proxy. Since proxied contracts do not make use of a constructor, it's common to move constructor logic to an
 * external initializer function, usually called `initialize`. It then becomes necessary to protect this initializer
 * function so it can only be called once. The {initializer} modifier provided by this contract will have this effect.
 *
 * The initialization functions use a version number. Once a version number is used, it is consumed and cannot be reused.
 * This mechanism prevents re-execution of each "step" but allows the creation of new initialization steps in case an
 * initializer function is called multiple times.
 *
 * WARNING: The initializer modifier is designed to be used in a chain of initializer functions. Calling `initialize` in
 * a transaction that also calls another initializer function will revert.
 *
 * TIP: To avoid leaving the proxy in an uninitialized state, the initializer function should be called as early as
 * possible by providing the encoded function call as the `_data` argument to {ERC1967Proxy-constructor}.
 *
 * CAUTION: When used with inheritance, manual care must be taken to not invoke a parent initializer twice, or to ensure
 * that all initializers are idempotent. This is not verified automatically as constructors are by Solidity.
 *
 * [CAUTION]
 * ====
 * Avoid leaving a contract uninitialized.
 *
 * An uninitialized contract can be taken over by an attacker. This applies to both a proxy and its implementation
 * contract, which may impact the proxy. To prevent the implementation contract from being used, you should invoke
 * the {_disableInitializers} function in the constructor to automatically lock it when it is deployed:
 *
 * [.hljs-theme-light.nopadding]
 * ```
 * /// @custom:oz-upgrades-unsafe-allow constructor
 * constructor() {
 *     _disableInitializers();
 * }
 * ```
 * ====
 */
abstract contract Initializable {
    /**
     * @dev Storage of the initializable contract.
     *
     * It's implemented on a custom ERC-7201 namespace to reduce the risk of storage collisions
     * when using with upgradeable contracts.
     *
     * @custom:storage-location erc7201:openzeppelin.storage.Initializable
     */
    struct InitializableStorage {
        /**
         * @dev Indicates that the contract has been initialized.
         */
        uint64 _initialized;
        /**
         * @dev Indicates that the contract is in the process of being initialized.
         */
        bool _initializing;
    }

    // keccak256(abi.encode(uint256(keccak256("openzeppelin.storage.Initializable")) - 1)) & ~bytes32(uint256(0xff))
    bytes32 private constant INITIALIZABLE_STORAGE =
        0xf0c57e16840a040ae88d8c2fca2b0e5f4d1b1f0f5f5f5f5f5f5f5f5f5f5f5f5f;

    /**
     * @dev The contract is already initialized.
     */
    error InvalidInitialization();

    /**
     * @dev The contract is not initializing.
     */
    error NotInitializing();

    /**
     * @dev Triggered when the contract has been initialized or reinitialized.
     */
    event Initialized(uint64 version);

    /**
     * @dev A modifier that defines a protected initializer function that can be invoked at most once. In its scope,
     * `onlyInitializing` functions can be used to initialize parent contracts.
     *
     * Similar to `reinitializer(1)`, except that functions marked with `initializer` can be nested in the context of a
     * constructor executed by a proxy that is marked as `initialized`.
     *
     * Note: If the contract is deployed via a proxy, the constructor will not be executed. The initializer function
     * must be called manually.
     */
    modifier initializer() {
        // solhint-disable-next-line var-name-mixedcase
        InitializableStorage storage $ = _getInitializableStorage();

        // Cache values to avoid duplicated sloads
        uint64 initialized = $._initialized;
        bool initializing = $._initializing;

        // If the contract is initializing, it can be reinitialized
        if (!(initializing || initialized == 0)) {
            revert("InvalidInitialization");
        }
        if (initializing) {
            // If the contract is initializing, it can be reinitialized
            _;
            return;
        }
        // Mark the contract as initializing
        $._initializing = true;
        $._initialized = 1;
        _;
        // Mark the contract as initialized
        $._initializing = false;
        // Set the storage slot to the initialized value
        $._initialized = 1;
    }

    /**
     * @dev A modifier that defines a protected reinitializer function that can be invoked at most once, and only if the
     * contract hasn't been initialized to a greater version before. In its scope, `onlyInitializing` functions can be
     * used to initialize parent contracts.
     *
     * A reinitializer may be used after the original initialization step. This is essential to configure modules that
     * are added through upgrades and that require initialization.
     *
     * When `version` is 1, this modifier is similar to `initializer`, except that functions marked with `reinitializer`
     * cannot be nested. If one is invoked in the context of another, execution will revert.
     *
     * Note: If the contract is deployed via a proxy, the constructor will not be executed. The reinitializer function
     * must be called manually.
     */
    modifier reinitializer(uint64 version) {
        // solhint-disable-next-line var-name-mixedcase
        InitializableStorage storage $ = _getInitializableStorage();

        if ($._initializing || $._initialized >= version) {
            revert("InvalidInitialization");
        }
        $._initializing = true;
        $._initialized = version;
        _;
        $._initializing = false;
        // Set the storage slot to the initialized value
        $._initialized = version;
    }

    /**
     * @dev Modifier to protect an initialization function so that it can only be invoked by functions with the
     * {initializer} and {reinitializer} modifiers. Direct invocation will revert.
     */
    modifier onlyInitializing() {
        _checkInitializing();
        _;
    }

    /**
     * @dev Reverts if the contract is not initializing.
     */
    function _checkInitializing() internal view virtual {
        if (!_getInitializableStorage()._initializing) {
            revert("NotInitializing");
        }
    }

    /**
     * @dev Locks the contract, preventing any future reinitialization. This cannot be part of an initializer call.
     * Calling this in the constructor of a contract will prevent that contract from being initialized or reinitialized
     * to any version.
     */
    function _disableInitializers() internal virtual {
        // solhint-disable-next-line var-name-mixedcase
        InitializableStorage storage $ = _getInitializableStorage();
        if ($._initializing) {
            revert("InvalidInitialization");
        }
        // Set the storage slot to the initialized value
        $._initialized = 1;
    }

    /**
     * @dev Returns the storage slot for the initializable contract.
     */
    function _getInitializableStorage() private pure returns (InitializableStorage storage $) {
        // Use inline assembly to get the storage slot
        assembly {
            $.slot := INITIALIZABLE_STORAGE
        }
    }
}