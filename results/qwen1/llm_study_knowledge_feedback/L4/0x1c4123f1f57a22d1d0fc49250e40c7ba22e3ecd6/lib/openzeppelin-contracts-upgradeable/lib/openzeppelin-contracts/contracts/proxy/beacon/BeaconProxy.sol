contract BeaconProxy {
    address private _beacon;

    @mutableSigner(payer)
    constructor(address beacon, bytes memory data) {
        _beacon = beacon;
    }

    function _implementation() internal view virtual returns (address) {
        return IBeacon(_getBeacon()).implementation();
    }

    function _getBeacon() internal view virtual returns (address) {
        return _beacon;
    }
}

interface IBeacon {
    function implementation() external view returns (address);
}