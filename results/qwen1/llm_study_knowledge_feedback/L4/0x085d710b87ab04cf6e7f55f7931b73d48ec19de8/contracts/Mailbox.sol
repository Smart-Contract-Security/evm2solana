import {Versioned} from "./upgrade/Versioned.sol";
import {Indexed} from "./libs/Indexed.sol";
import {Message} from "./libs/Message.sol";
import {TypeCasts} from "./libs/TypeCasts.sol";
import {IInterchainSecurityModule, ISpecifiesInterchainSecurityModule} from "./interfaces/IInterchainSecurityModule.sol";
import {IPostDispatchHook} from "./interfaces/hooks/IPostDispatchHook.sol";
import {IMessageRecipient} from "./interfaces/IMessageRecipient.sol";
import {IMailbox} from "./interfaces/IMailbox.sol";
import {PackageVersioned} from "./PackageVersioned.sol";

@program_id("Mai1box1111111111111111111111111111111111111")
contract Mailbox is
    IMailbox,
    Indexed,
    Versioned,
    PackageVersioned
{
    using Message for bytes;
    using TypeCasts for bytes32;
    using TypeCasts for address;

    uint32 public localDomain;
    uint32 public nonce;
    bytes32 public latestDispatchedId;
    IInterchainSecurityModule public defaultIsm;
    IPostDispatchHook public defaultHook;
    IPostDispatchHook public requiredHook;

    struct Delivery {
        address processor;
        uint48 blockNumber;
    }

    mapping(bytes32 => Delivery) internal deliveries;
    address public owner;

    event DefaultIsmSet(address module);
    event DefaultHookSet(address hook);
    event RequiredHookSet(address hook);

    @payer(payer)
    @space(1024)
    constructor(uint32 _localDomain) {
        localDomain = _localDomain;
        owner = tx.accounts.payer.key;
    }

    modifier onlyOwner() {
        require(tx.accounts.payer.key == owner, "not owner");
        _;
    }

    function initialize(
        address _owner,
        address _defaultIsm,
        address _defaultHook,
        address _requiredHook
    ) external {
        setDefaultIsm(_defaultIsm);
        setDefaultHook(_defaultHook);
        setRequiredHook(_requiredHook);
        owner = _owner;
    }

    function transferOwnership(address newOwner) public onlyOwner {
        owner = newOwner;
    }

    @account(payer, writable, signer)
    function dispatch(
        uint32 _destinationDomain,
        bytes32 _recipientAddress,
        bytes calldata _messageBody
    ) external override returns (bytes32) {
        return
            dispatch(
                _destinationDomain,
                _recipientAddress,
                _messageBody,
                _messageBody[0:0],
                defaultHook
            );
    }

    @account(payer, writable, signer)
    function dispatch(
        uint32 destinationDomain,
        bytes32 recipientAddress,
        bytes calldata messageBody,
        bytes calldata hookMetadata
    ) external override returns (bytes32) {
        return
            dispatch(
                destinationDomain,
                recipientAddress,
                messageBody,
                hookMetadata,
                defaultHook
            );
    }

    function quoteDispatch(
        uint32 destinationDomain,
        bytes32 recipientAddress,
        bytes calldata messageBody
    ) external view returns (uint64) {
        return
            quoteDispatch(
                destinationDomain,
                recipientAddress,
                messageBody,
                messageBody[0:0],
                defaultHook
            );
    }

    function quoteDispatch(
        uint32 destinationDomain,
        bytes32 recipientAddress,
        bytes calldata messageBody,
        bytes calldata defaultHookMetadata
    ) external view returns (uint64) {
        return
            quoteDispatch(
                destinationDomain,
                recipientAddress,
                messageBody,
                defaultHookMetadata,
                defaultHook
            );
    }

    @account(payer, writable, signer)
    @account(clock)
    function process(
        bytes calldata _metadata,
        bytes calldata _message
    ) external override {
        require(_message.version() == VERSION, "bad version");
        require(
            _message.destination() == localDomain,
            "unexpected destination"
        );

        bytes32 _id = _message.id();
        require(delivered(_id) == false, "already delivered");

        address recipient = _message.recipientAddress();
        IInterchainSecurityModule ism = recipientIsm(recipient);

        deliveries[_id] = Delivery({
            processor: tx.accounts.payer.key,
            blockNumber: uint48(block.number)
        });
        emit Process(_message.origin(), _message.sender(), recipient);
        emit ProcessId(_id);

        require(
            ism.verify(_metadata, _message),
            "ISM verification failed"
        );

        IMessageRecipient(recipient).handle(
            _message.origin(),
            _message.sender(),
            _message.body()
        );
    }

    function processor(bytes32 _id) external view returns (address) {
        return deliveries[_id].processor;
    }

    function processedAt(bytes32 _id) external view returns (uint48) {
        return deliveries[_id].blockNumber;
    }

    @account(payer, writable, signer)
    function dispatch(
        uint32 destinationDomain,
        bytes32 recipientAddress,
        bytes calldata messageBody,
        bytes calldata metadata,
        IPostDispatchHook hook
    ) public virtual returns (bytes32) {
        if (hook == IPostDispatchHook(address(0))) {
            hook = defaultHook;
        }

        bytes memory message = _buildMessage(
            destinationDomain,
            recipientAddress,
            messageBody
        );
        bytes32 id = message.id();

        latestDispatchedId = id;
        nonce += 1;
        emit Dispatch(tx.accounts.payer.key, destinationDomain, recipientAddress, message);
        emit DispatchId(id);

        uint64 requiredValue = requiredHook.quoteDispatch(metadata, message);
        requiredHook.postDispatch(metadata, message);
        hook.postDispatch(metadata, message);

        return id;
    }

    function quoteDispatch(
        uint32 destinationDomain,
        bytes32 recipientAddress,
        bytes calldata messageBody,
        bytes calldata metadata,
        IPostDispatchHook hook
    ) public view returns (uint64) {
        if (hook == IPostDispatchHook(address(0))) {
            hook = defaultHook;
        }

        bytes memory message = _buildMessage(
            destinationDomain,
            recipientAddress,
            messageBody
        );
        return
            requiredHook.quoteDispatch(metadata, message) +
            hook.quoteDispatch(metadata, message);
    }

    function delivered(bytes32 _id) public view override returns (bool) {
        return deliveries[_id].blockNumber > 0;
    }

    function setDefaultIsm(address _module) public onlyOwner {
        defaultIsm = IInterchainSecurityModule(_module);
        emit DefaultIsmSet(_module);
    }

    function setDefaultHook(address _hook) public onlyOwner {
        defaultHook = IPostDispatchHook(_hook);
        emit DefaultHookSet(_hook);
    }

    function setRequiredHook(address _hook) public onlyOwner {
        requiredHook = IPostDispatchHook(_hook);
        emit RequiredHookSet(_hook);
    }

    function recipientIsm(
        address _recipient
    ) public view returns (IInterchainSecurityModule) {
        return defaultIsm;
    }

    function _buildMessage(
        uint32 destinationDomain,
        bytes32 recipientAddress,
        bytes calldata messageBody
    ) internal view returns (bytes memory) {
        return
            Message.formatMessage(
                VERSION,
                nonce,
                localDomain,
                tx.accounts.payer.key.addressToBytes32(),
                destinationDomain,
                recipientAddress,
                messageBody
            );
    }
}