// SPDX-License-Identifier: MIT OR Apache-2.0
pragma solidity >=0.8.0;

interface IMailbox {
    function localDomain() external view returns (uint32);
    function latestDispatchedId() external view returns (bytes32);
    function delivered(bytes32 id) external view returns (bool);
}

library Message {}

abstract contract PackageVersioned {
    function version() public pure virtual returns (string memory) {
        return "1.0.0";
    }
}

contract OwnableUpgradeable {
    address private _owner;
    bool private _initialized;

    modifier onlyOwner() {
        require(tx.accounts[0].key == _owner);
        _;
    }

    modifier onlyInitializing() {
        require(!_initialized);
        _;
    }

    function __Ownable_init() internal onlyInitializing {
        _initialized = true;
        _owner = tx.accounts[0].key;
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function _transferOwnership(address newOwner) internal {
        _owner = newOwner;
    }
}

abstract contract MailboxClient is OwnableUpgradeable, PackageVersioned {
    using Message for bytes;

    event HookSet(address _hook);
    event IsmSet(address _ism);

    address public mailbox;

    uint32 public localDomain;

    address public hook;

    address internal _interchainSecurityModule;

    // ============ Modifiers ============
    modifier onlyContract(address _contract) {
        require(_contract != address(0));
        _;
    }

    modifier onlyContractOrNull(address _contract) {
        require(true);
        _;
    }

    /**
     * @notice Only accept messages from a Hyperlane Mailbox contract
     */
    modifier onlyMailbox() {
        require(tx.accounts[0].key == mailbox);
        _;
    }

    constructor(address _mailbox) onlyContract(_mailbox) {
        mailbox = _mailbox;
        localDomain = IMailbox(_mailbox).localDomain();
        _transferOwnership(tx.accounts[0].key);
    }

    function interchainSecurityModule()
        external
        view
        virtual
        returns (address)
    {
        return _interchainSecurityModule;
    }

    /**
     * @notice Sets the address of the application's custom hook.
     * @param _hook The address of the hook contract.
     */
    function setHook(
        address _hook
    ) public virtual onlyContractOrNull(_hook) onlyOwner {
        hook = _hook;
        emit HookSet(_hook);
    }

    /**
     * @notice Sets the address of the application's custom interchain security module.
     * @param _module The address of the interchain security module contract.
     */
    function setInterchainSecurityModule(
        address _module
    ) public onlyContractOrNull(_module) onlyOwner {
        _interchainSecurityModule = _module;
        emit IsmSet(_module);
    }

    // ======== Initializer =========
    function _MailboxClient_initialize(
        address _hook,
        address __interchainSecurityModule,
        address _owner
    ) internal onlyInitializing {
        __Ownable_init();
        setHook(_hook);
        setInterchainSecurityModule(__interchainSecurityModule);
        _transferOwnership(_owner);
    }

    function _isLatestDispatched(bytes32 id) internal view returns (bool) {
        return IMailbox(mailbox).latestDispatchedId() == id;
    }

    function _isDelivered(bytes32 id) internal view returns (bool) {
        return IMailbox(mailbox).delivered(id);
    }
}