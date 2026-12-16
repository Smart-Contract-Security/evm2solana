// SPDX-License-Identifier: MIT OR Apache-2.0
pragma solidity >=0.8.0;

interface IMessageRecipient {
    function handle(uint32 _origin, bytes32 _sender, bytes calldata _message) external payable;
}

interface IPostDispatchHook {
}

contract MailboxClient {
    address public mailbox;
    address public hook;
    address public owner;

    constructor(address _mailbox) {
        mailbox = _mailbox;
        owner = msg.sender;
    }

    modifier onlyOwner() {
        require(msg.sender == owner, "!owner");
        _;
    }

    modifier onlyMailbox() {
        require(msg.sender == mailbox, "!mailbox");
        _;
    }
}

library EnumerableMapExtended {
    struct UintToBytes32Map {
        uint32[] keys;
        mapping(uint32 => bytes32) values;
        mapping(uint32 => bool) contains;
    }

    function set(UintToBytes32Map storage map, uint32 key, bytes32 value) internal returns (bool) {
        if (!map.contains[key]) {
            map.keys.push(key);
            map.contains[key] = true;
        }
        map.values[key] = value;
        return true;
    }

    function tryGet(UintToBytes32Map storage map, uint32 key) internal view returns (bool, bytes32) {
        if (map.contains[key]) {
            return (true, map.values[key]);
        }
        return (false, bytes32(0));
    }

    function remove(UintToBytes32Map storage map, uint32 key) internal returns (bool) {
        if (!map.contains[key]) {
            return false;
        }
        delete map.contains[key];
        delete map.values[key];
        for (uint256 i = 0; i < map.keys.length; i++) {
            if (map.keys[i] == key) {
                map.keys[i] = map.keys[map.keys.length - 1];
                map.keys.pop();
                break;
            }
        }
        return true;
    }

    function uint32Keys(UintToBytes32Map storage map) internal view returns (uint32[] memory) {
        uint256 count = 0;
        for (uint256 i = 0; i < map.keys.length; i++) {
            if (map.contains[map.keys[i]]) {
                count++;
            }
        }
        uint32[] memory result = new uint32[](count);
        uint256 idx = 0;
        for (uint256 i = 0; i < map.keys.length; i++) {
            if (map.contains[map.keys[i]]) {
                result[idx] = map.keys[i];
                idx++;
            }
        }
        return result;
    }
}

abstract contract Router is MailboxClient, IMessageRecipient {
    using EnumerableMapExtended for EnumerableMapExtended.UintToBytes32Map;

    EnumerableMapExtended.UintToBytes32Map internal _routers;

    constructor(address _mailbox) MailboxClient(_mailbox) {}

    function domains() external view returns (uint32[] memory) {
        return _routers.uint32Keys();
    }

    function routers(uint32 _domain) public view virtual returns (bytes32) {
        (, bytes32 _router) = _routers.tryGet(_domain);
        return _router;
    }

    function unenrollRemoteRouter(uint32 _domain) external virtual onlyOwner {
        _unenrollRemoteRouter(_domain);
    }

    function enrollRemoteRouter(
        uint32 _domain,
        bytes32 _router
    ) external virtual onlyOwner {
        _enrollRemoteRouter(_domain, _router);
    }

    function enrollRemoteRouters(
        uint32[] calldata _domains,
        bytes32[] calldata _addresses
    ) external virtual onlyOwner {
        require(_domains.length == _addresses.length, "!length");
        uint256 length = _domains.length;
        for (uint256 i = 0; i < length; i += 1) {
            _enrollRemoteRouter(_domains[i], _addresses[i]);
        }
    }

    function unenrollRemoteRouters(
        uint32[] calldata _domains
    ) external virtual onlyOwner {
        uint256 length = _domains.length;
        for (uint256 i = 0; i < length; i += 1) {
            _unenrollRemoteRouter(_domains[i]);
        }
    }

    function handle(
        uint32 _origin,
        bytes32 _sender,
        bytes calldata _message
    ) external payable virtual override onlyMailbox {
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
        return string.concat("No router enrolled for domain: ", _uint32ToString(_domain));
    }

    function _uint32ToString(uint32 value) internal pure returns (string memory) {
        if (value == 0) {
            return "0";
        }
        uint32 temp = value;
        uint256 digits;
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

    function _Router_dispatch(
        uint32 _destinationDomain,
        uint256 _value,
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
        uint256 _value,
        bytes memory _messageBody,
        bytes memory _hookMetadata,
        address _hook
    ) internal returns (bytes32) {
        bytes32 _router = _mustHaveRemoteRouter(_destinationDomain);
        return
            IMailbox(mailbox).dispatch{value: _value}(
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
    ) internal view returns (uint256) {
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
    ) internal view returns (uint256) {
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
        uint32 destinationDomain,
        bytes32 recipientAddress,
        bytes memory messageBody,
        bytes memory hookMetadata,
        IPostDispatchHook hook
    ) external payable returns (bytes32);

    function quoteDispatch(
        uint32 destinationDomain,
        bytes32 recipientAddress,
        bytes memory messageBody,
        bytes memory hookMetadata,
        IPostDispatchHook hook
    ) external view returns (uint256);
}