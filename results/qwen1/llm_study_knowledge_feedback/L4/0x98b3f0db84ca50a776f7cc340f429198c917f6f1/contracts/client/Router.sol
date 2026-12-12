import "solana";

interface IMessageRecipient {
    function handle(uint32 _origin, bytes32 _sender, bytes calldata _message) external;
}

interface IPostDispatchHook {
}

contract MailboxClient {
    address internal mailbox;
    address internal hook;
    address internal owner;

    constructor(address _mailbox) {
        mailbox = _mailbox;
        owner = tx.accounts.dataAccount.key;
    }

    modifier onlyOwner() {
        require(tx.accounts.dataAccount.key == owner, "!owner");
        _;
    }

    modifier onlyMailbox() {
        require(tx.accounts.dataAccount.key == mailbox, "!mailbox");
        _;
    }
}

library EnumerableMapExtended {
    struct UintToBytes32Map {
        uint32[] keys;
        bytes32[] values;
    }

    function set(UintToBytes32Map storage map, uint32 key, bytes32 value) internal returns (bool) {
        for (uint64 i = 0; i < map.keys.length; i++) {
            if (map.keys[i] == key) {
                map.values[i] = value;
                return true;
            }
        }
        map.keys.push(key);
        map.values.push(value);
        return true;
    }

    function remove(UintToBytes32Map storage map, uint32 key) internal returns (bool) {
        for (uint64 i = 0; i < map.keys.length; i++) {
            if (map.keys[i] == key) {
                map.keys[i] = map.keys[map.keys.length - 1];
                map.values[i] = map.values[map.values.length - 1];
                map.keys.pop();
                map.values.pop();
                return true;
            }
        }
        return false;
    }

    function tryGet(UintToBytes32Map storage map, uint32 key) internal view returns (bool, bytes32) {
        for (uint64 i = 0; i < map.keys.length; i++) {
            if (map.keys[i] == key) {
                return (true, map.values[i]);
            }
        }
        return (false, bytes32(0));
    }

    function uint32Keys(UintToBytes32Map storage map) internal view returns (uint32[] memory) {
        return map.keys;
    }
}

library Strings {
    function toString(uint32 value) internal pure returns (string memory) {
        if (value == 0) {
            return "0";
        }
        uint32 temp = value;
        uint64 digits = 0;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(digits);
        while (value != 0) {
            digits -= 1;
            buffer[digits] = bytes1(uint8(48 + uint32(value % 10)));
            value /= 10;
        }
        return string(buffer);
    }
}

@program_id("RouterProgram11111111111111111111111111111111")
abstract contract Router is MailboxClient, IMessageRecipient {
    using EnumerableMapExtended for EnumerableMapExtended.UintToBytes32Map;
    using Strings for uint32;

    EnumerableMapExtended.UintToBytes32Map internal _routers;

    constructor(address _mailbox) MailboxClient(_mailbox) {}

    @account(dataAccount, writable)
    function domains() external view returns (uint32[] memory) {
        return _routers.uint32Keys();
    }

    @account(dataAccount)
    function routers(uint32 _domain) public view virtual returns (bytes32) {
        (, bytes32 _router) = _routers.tryGet(_domain);
        return _router;
    }

    @account(dataAccount, writable, signer)
    function unenrollRemoteRouter(uint32 _domain) external virtual onlyOwner {
        _unenrollRemoteRouter(_domain);
    }

    @account(dataAccount, writable, signer)
    function enrollRemoteRouter(
        uint32 _domain,
        bytes32 _router
    ) external virtual onlyOwner {
        _enrollRemoteRouter(_domain, _router);
    }

    @account(dataAccount, writable, signer)
    function enrollRemoteRouters(
        uint32[] calldata _domains,
        bytes32[] calldata _addresses
    ) external virtual onlyOwner {
        require(_domains.length == _addresses.length, "!length");
        uint64 length = uint64(_domains.length);
        for (uint64 i = 0; i < length; i += 1) {
            _enrollRemoteRouter(_domains[i], _addresses[i]);
        }
    }

    @account(dataAccount, writable, signer)
    function unenrollRemoteRouters(
        uint32[] calldata _domains
    ) external virtual onlyOwner {
        uint64 length = uint64(_domains.length);
        for (uint64 i = 0; i < length; i += 1) {
            _unenrollRemoteRouter(_domains[i]);
        }
    }

    @account(dataAccount, writable)
    @account(mailboxAccount)
    function handle(
        uint32 _origin,
        bytes32 _sender,
        bytes calldata _message
    ) external virtual override onlyMailbox {
        bytes32 _router = _mustHaveRemoteRouter(_origin);
        require(_router == _sender, "Enrolled router does not match sender");
        _handle(_origin, _sender, _message);
    }

    function _handle(
        uint32 _origin,
        bytes32 _sender,
        bytes calldata _message
    ) internal virtual;

    function _enrollRemoteRouter(
        uint32 _domain,
        bytes32 _address
    ) internal virtual {
        _routers.set(_domain, _address);
    }

    function _unenrollRemoteRouter(uint32 _domain) internal virtual {
        require(_routers.remove(_domain), _domainNotFoundError(_domain));
    }

    function _isRemoteRouter(
        uint32 _domain,
        bytes32 _address
    ) internal view returns (bool) {
        return routers(_domain) == _address;
    }

    function _mustHaveRemoteRouter(
        uint32 _domain
    ) internal view returns (bytes32) {
        (bool contained, bytes32 _router) = _routers.tryGet(_domain);
        if (contained) {
            return _router;
        }
        revert(_domainNotFoundError(_domain));
    }

    function _domainNotFoundError(
        uint32 _domain
    ) internal pure returns (string memory) {
        return
            string.concat(
                "No router enrolled for domain: ",
                _domain.toString()
            );
    }

    function _Router_dispatch(
        uint32 _destinationDomain,
        uint64 _value,
        bytes memory _messageBody
    ) internal returns (bytes32) {
        return
            _Router_dispatch(
                _destinationDomain,
                _value,
                _messageBody,
                "",
                hook
            );
    }

    function _Router_dispatch(
        uint32 _destinationDomain,
        uint64 _value,
        bytes memory _messageBody,
        bytes memory _hookMetadata,
        address _hook
    ) internal returns (bytes32) {
        bytes32 _router = _mustHaveRemoteRouter(_destinationDomain);
        return
            IMailbox(mailbox).dispatch(
                _destinationDomain,
                _router,
                _messageBody,
                _hookMetadata,
                IPostDispatchHook(_hook)
            );
    }

    function _Router_quoteDispatch(
        uint32 _destinationDomain,
        bytes memory _messageBody
    ) internal view returns (uint64) {
        return
            _Router_quoteDispatch(
                _destinationDomain,
                _messageBody,
                "",
                hook
            );
    }

    function _Router_quoteDispatch(
        uint32 _destinationDomain,
        bytes memory _messageBody,
        bytes memory _hookMetadata,
        address _hook
    ) internal view returns (uint64) {
        bytes32 _router = _mustHaveRemoteRouter(_destinationDomain);
        return
            IMailbox(mailbox).quoteDispatch(
                _destinationDomain,
                _router,
                _messageBody,
                _hookMetadata,
                IPostDispatchHook(_hook)
            );
    }
}

interface IMailbox {
    function dispatch(
        uint32 _destinationDomain,
        bytes32 _recipientAddress,
        bytes memory _messageBody,
        bytes memory _hookMetadata,
        IPostDispatchHook _hook
    ) external returns (bytes32);

    function quoteDispatch(
        uint32 _destinationDomain,
        bytes32 _recipientAddress,
        bytes memory _messageBody,
        bytes memory _hookMetadata,
        IPostDispatchHook _hook
    ) external view returns (uint64);
}