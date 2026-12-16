// SPDX-License-Identifier: MIT OR Apache-2.0

interface IMailbox {
    function localDomain() external view returns (uint32);
    function latestDispatchedId() external view returns (bytes32);
    function delivered(bytes32 id) external view returns (bool);
}

interface IPostDispatchHook {}

interface IInterchainSecurityModule {}

library Message {}

abstract contract PackageVersioned {}

abstract contract OwnableUpgradeable {
    address private _owner;
    bool private _initialized;

    modifier onlyOwner() {
        require(tx.accounts.dataAccount.key == _owner, "Ownable: caller is not the owner");
        _;
    }

    modifier onlyInitializing() {
        require(!_initialized, "Already initialized");
        _;
    }

    function __Ownable_init() internal onlyInitializing {
        _initialized = true;
    }

    function _transferOwnership(address newOwner) internal {
        _owner = newOwner;
    }

    function owner() public view returns (address) {
        return _owner;
    }
}

@program_id("Mai1boxC1ientProgram1111111111111111111111111")
abstract contract MailboxClient is OwnableUpgradeable, PackageVersioned {
    event HookSet(address _hook);
    event IsmSet(address _ism);

    @mutableSigner(dataAccount)
    AccountInfo dataAccount;

    IMailbox public mailbox;

    uint32 public localDomain;

    IPostDispatchHook public hook;

    IInterchainSecurityModule internal _interchainSecurityModule;

    uint64[48] private __GAP;

    constructor(@mutableSigner dataAccount: AccountInfo, address _mailbox) {
        mailbox = IMailbox(_mailbox);
        localDomain = mailbox.localDomain();
        _transferOwnership(tx.accounts.dataAccount.key);
    }

    function interchainSecurityModule()
        external
        view
        virtual
        returns (IInterchainSecurityModule)
    {
        return _interchainSecurityModule;
    }

    function setHook(
        address _hook
    ) public virtual onlyOwner {
        hook = IPostDispatchHook(_hook);
        emit HookSet(_hook);
    }

    function setInterchainSecurityModule(
        address _module
    ) public onlyOwner {
        _interchainSecurityModule = IInterchainSecurityModule(_module);
        emit IsmSet(_module);
    }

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
        return mailbox.latestDispatchedId() == id;
    }

    function _isDelivered(bytes32 id) internal view returns (bool) {
        return mailbox.delivered(id);
    }
}