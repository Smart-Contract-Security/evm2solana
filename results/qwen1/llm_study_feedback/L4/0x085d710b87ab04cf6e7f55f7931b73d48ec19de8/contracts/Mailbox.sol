// SPDX-License-Identifier: MIT OR Apache-2.0
pragma solidity >=0.8.0;

interface IInterchainSecurityModule {
    function verify(bytes calldata metadata, bytes calldata message) external returns (bool);
}

interface ISpecifiesInterchainSecurityModule {
    function interchainSecurityModule() external view returns (address);
}

interface IPostDispatchHook {
    function quoteDispatch(bytes calldata metadata, bytes memory message) external view returns (uint256);
    function postDispatch(bytes calldata metadata, bytes memory message) external payable;
}

interface IMessageRecipient {
    function handle(uint32 origin, bytes32 sender, bytes calldata body) external payable;
}

library TypeCasts {
    function addressToBytes32(address addr) internal pure returns (bytes32) {
        return bytes32(uint256(uint160(addr)));
    }
    function bytes32ToAddress(bytes32 b) internal pure returns (address) {
        return address(uint160(uint256(b)));
    }
}

library MessageLib {
    uint8 constant VERSION_OFFSET = 0;
    uint8 constant NONCE_OFFSET = 1;
    uint8 constant ORIGIN_OFFSET = 5;
    uint8 constant SENDER_OFFSET = 9;
    uint8 constant DESTINATION_OFFSET = 41;
    uint8 constant RECIPIENT_OFFSET = 45;
    uint8 constant BODY_OFFSET = 77;

    function version(bytes memory msg_) internal pure returns (uint8) {
        return uint8(msg_[VERSION_OFFSET]);
    }

    function nonce(bytes memory msg_) internal pure returns (uint32) {
        return uint32(bytes4(msg_[NONCE_OFFSET:NONCE_OFFSET+4]));
    }

    function origin(bytes memory msg_) internal pure returns (uint32) {
        return uint32(bytes4(msg_[ORIGIN_OFFSET:ORIGIN_OFFSET+4]));
    }

    function sender(bytes memory msg_) internal pure returns (bytes32) {
        return bytes32(msg_[SENDER_OFFSET:SENDER_OFFSET+32]);
    }

    function destination(bytes memory msg_) internal pure returns (uint32) {
        return uint32(bytes4(msg_[DESTINATION_OFFSET:DESTINATION_OFFSET+4]));
    }

    function recipientAddress(bytes memory msg_) internal pure returns (address) {
        bytes32 r = bytes32(msg_[RECIPIENT_OFFSET:RECIPIENT_OFFSET+32]);
        return address(uint160(uint256(r)));
    }

    function body(bytes memory msg_) internal pure returns (bytes memory) {
        if (msg_.length <= BODY_OFFSET) return new bytes(0);
        uint256 len = msg_.length - BODY_OFFSET;
        bytes memory result = new bytes(len);
        for (uint256 i = 0; i < len; i++) {
            result[i] = msg_[BODY_OFFSET + i];
        }
        return result;
    }

    function id(bytes memory msg_) internal pure returns (bytes32) {
        return keccak256(msg_);
    }

    function formatMessage(
        uint8 _version,
        uint32 _nonce,
        uint32 _originDomain,
        bytes32 _sender,
        uint32 _destinationDomain,
        bytes32 _recipient,
        bytes calldata _body
    ) internal pure returns (bytes memory) {
        bytes memory packed = new bytes(BODY_OFFSET + _body.length);
        packed[0] = bytes1(_version);
        bytes4 nonceB = bytes4(_nonce);
        bytes4 originB = bytes4(_originDomain);
        bytes4 destB = bytes4(_destinationDomain);
        for (uint256 i = 0; i < 4; i++) {
            packed[NONCE_OFFSET + i] = nonceB[i];
            packed[ORIGIN_OFFSET + i] = originB[i];
            packed[DESTINATION_OFFSET + i] = destB[i];
        }
        for (uint256 i = 0; i < 32; i++) {
            packed[SENDER_OFFSET + i] = _sender[i];
            packed[RECIPIENT_OFFSET + i] = _recipient[i];
        }
        for (uint256 i = 0; i < _body.length; i++) {
            packed[BODY_OFFSET + i] = _body[i];
        }
        return packed;
    }
}

@program_id("Mai1box111111111111111111111111111111111111")
contract Mailbox {
    using TypeCasts for address;

    uint8 public constant VERSION = 3;

    @payer(payer)
    @space(512)
    struct MailboxData {
        bool initialized;
        uint32 localDomain;
        address owner;
        uint32 nonce;
        bytes32 latestDispatchedId;
        address defaultIsm;
        address defaultHook;
        address requiredHook;
    }

    struct Delivery {
        address processor;
        uint48 blockNumber;
    }

    mapping(bytes32 => Delivery) internal deliveries;

    event DefaultIsmSet(address indexed module_);
    event DefaultHookSet(address indexed hook);
    event RequiredHookSet(address indexed hook);
    event Dispatch(address indexed sender, uint32 indexed destination, bytes32 indexed recipient, bytes message);
    event DispatchId(bytes32 indexed messageId);
    event Process(uint32 indexed origin, bytes32 indexed sender, address indexed recipient);
    event ProcessId(bytes32 indexed messageId);

    modifier onlyOwner(MailboxData storage data) {
        require(tx.accounts[0].key == data.owner);
        _;
    }

    constructor(@seed bytes seed, uint32 _localDomain) {
        MailboxData storage data = get_data(seed);
        data.localDomain = _localDomain;
    }

    function initialize(
        @seed bytes seed,
        address _owner,
        address _defaultIsm,
        address _defaultHook,
        address _requiredHook
    ) external {
        MailboxData storage data = get_data(seed);
        data.owner = _owner;
        setDefaultIsm(seed, _defaultIsm);
        setDefaultHook(seed, _defaultHook);
        setRequiredHook(seed, _requiredHook);
    }

    function transferOwnership(@seed bytes seed, address newOwner) public {
        MailboxData storage data = get_data(seed);
        require(tx.accounts[0].key == data.owner);
        data.owner = newOwner;
    }

    function dispatch(
        @seed bytes seed,
        uint32 _destinationDomain,
        bytes32 _recipientAddress,
        bytes calldata _messageBody
    ) external payable returns (bytes32) {
        MailboxData storage data = get_data(seed);
        bytes memory emptyMetadata = new bytes(0);
        return dispatchInternal(
            seed,
            _destinationDomain,
            _recipientAddress,
            _messageBody,
            emptyMetadata,
            data.defaultHook
        );
    }

    function dispatchWithMetadata(
        @seed bytes seed,
        uint32 destinationDomain,
        bytes32 recipientAddress,
        bytes calldata messageBody,
        bytes calldata hookMetadata
    ) external payable returns (bytes32) {
        MailboxData storage data = get_data(seed);
        return dispatchInternal(
            seed,
            destinationDomain,
            recipientAddress,
            messageBody,
            hookMetadata,
            data.defaultHook
        );
    }

    function quoteDispatch(
        @seed bytes seed,
        uint32 destinationDomain,
        bytes32 recipientAddress,
        bytes calldata messageBody
    ) external view returns (uint256 fee) {
        MailboxData storage data = get_data(seed);
        bytes memory emptyMetadata = new bytes(0);
        return quoteDispatchInternal(
            seed,
            destinationDomain,
            recipientAddress,
            messageBody,
            emptyMetadata,
            data.defaultHook
        );
    }

    function quoteDispatchWithMetadata(
        @seed bytes seed,
        uint32 destinationDomain,
        bytes32 recipientAddress,
        bytes calldata messageBody,
        bytes calldata defaultHookMetadata
    ) external view returns (uint256 fee) {
        MailboxData storage data = get_data(seed);
        return quoteDispatchInternal(
            seed,
            destinationDomain,
            recipientAddress,
            messageBody,
            defaultHookMetadata,
            data.defaultHook
        );
    }

    function process(
        @seed bytes seed,
        bytes calldata _metadata,
        bytes calldata _message
    ) external payable {
        MailboxData storage data = get_data(seed);
        bytes memory msgMem = _message;
        require(MessageLib.version(msgMem) == VERSION);
        require(MessageLib.destination(msgMem) == data.localDomain);

        bytes32 _id = MessageLib.id(msgMem);
        require(!delivered(_id));

        address recipient = MessageLib.recipientAddress(msgMem);
        address ismAddr = recipientIsm(recipient);

        deliveries[_id] = Delivery({
            processor: tx.accounts[0].key,
            blockNumber: uint48(block.number)
        });
        emit Process(MessageLib.origin(msgMem), MessageLib.sender(msgMem), recipient);
        emit ProcessId(_id);

        require(IInterchainSecurityModule(ismAddr).verify(_metadata, msgMem));

        IMessageRecipient(recipient).handle{value: msg.value}(
            MessageLib.origin(msgMem),
            MessageLib.sender(msgMem),
            MessageLib.body(msgMem)
        );
    }

    function processor(bytes32 _id) external view returns (address) {
        return deliveries[_id].processor;
    }

    function processedAt(bytes32 _id) external view returns (uint48) {
        return deliveries[_id].blockNumber;
    }

    function dispatchInternal(
        @seed bytes seed,
        uint32 destinationDomain,
        bytes32 recipientAddress,
        bytes calldata messageBody,
        bytes calldata metadata,
        address hook
    ) public payable returns (bytes32) {
        MailboxData storage data = get_data(seed);
        if (hook == address(0)) {
            hook = data.defaultHook;
        }

        bytes memory message = _buildMessage(
            seed,
            destinationDomain,
            recipientAddress,
            messageBody
        );
        bytes32 id = MessageLib.id(message);

        data.latestDispatchedId = id;
        data.nonce += 1;
        emit Dispatch(tx.accounts[0].key, destinationDomain, recipientAddress, message);
        emit DispatchId(id);

        uint256 requiredValue = IPostDispatchHook(data.requiredHook).quoteDispatch(metadata, message);
        if (msg.value < requiredValue) {
            requiredValue = msg.value;
        }
        IPostDispatchHook(data.requiredHook).postDispatch{value: requiredValue}(metadata, message);
        IPostDispatchHook(hook).postDispatch{value: msg.value - requiredValue}(metadata, message);

        return id;
    }

    function quoteDispatchInternal(
        @seed bytes seed,
        uint32 destinationDomain,
        bytes32 recipientAddress,
        bytes calldata messageBody,
        bytes calldata metadata,
        address hook
    ) public view returns (uint256 fee) {
        MailboxData storage data = get_data(seed);
        if (hook == address(0)) {
            hook = data.defaultHook;
        }

        bytes memory message = _buildMessage(
            seed,
            destinationDomain,
            recipientAddress,
            messageBody
        );
        return
            IPostDispatchHook(data.requiredHook).quoteDispatch(metadata, message) +
            IPostDispatchHook(hook).quoteDispatch(metadata, message);
    }

    function delivered(bytes32 _id) public view returns (bool) {
        return deliveries[_id].blockNumber > 0;
    }

    function setDefaultIsm(@seed bytes seed, address _module) public {
        MailboxData storage data = get_data(seed);
        require(tx.accounts[0].key == data.owner);
        data.defaultIsm = _module;
        emit DefaultIsmSet(_module);
    }

    function setDefaultHook(@seed bytes seed, address _hook) public {
        MailboxData storage data = get_data(seed);
        require(tx.accounts[0].key == data.owner);
        data.defaultHook = _hook;
        emit DefaultHookSet(_hook);
    }

    function setRequiredHook(@seed bytes seed, address _hook) public {
        MailboxData storage data = get_data(seed);
        require(tx.accounts[0].key == data.owner);
        data.requiredHook = _hook;
        emit RequiredHookSet(_hook);
    }

    function recipientIsm(
        address _recipient
    ) public view returns (address) {
        try ISpecifiesInterchainSecurityModule(_recipient).interchainSecurityModule() returns (address ism) {
            if (ism != address(0)) {
                return ism;
            }
        } catch {}
        return address(0);
    }

    function _buildMessage(
        @seed bytes seed,
        uint32 destinationDomain,
        bytes32 recipientAddress,
        bytes calldata messageBody
    ) internal view returns (bytes memory) {
        MailboxData storage data = get_data(seed);
        return
            MessageLib.formatMessage(
                VERSION,
                data.nonce,
                data.localDomain,
                tx.accounts[0].key.addressToBytes32(),
                destinationDomain,
                recipientAddress,
                messageBody
            );
    }
}