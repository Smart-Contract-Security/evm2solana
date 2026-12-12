abstract contract ReentrancyGuardTransient {
    bool private _entered;

    modifier nonReentrant() {
        _nonReentrantBefore();
        _;
        _nonReentrantAfter();
    }

    modifier nonReentrantView() {
        _nonReentrantBeforeView();
        _;
    }

    function _nonReentrantBeforeView() private view {
        require(!_entered);
    }

    function _nonReentrantBefore() private {
        _nonReentrantBeforeView();
        _entered = true;
    }

    function _nonReentrantAfter() private {
        _entered = false;
    }

    function _reentrancyGuardEntered() internal view returns (bool) {
        return _entered;
    }
}