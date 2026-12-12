@program_id("DeLTuner11111111111111111111111111111111111")
contract DELTuner {
    uint8 public constant F_BASE_RADIUS           = 0;
    uint8 public constant F_ASPECT_RATIO          = 1;
    uint8 public constant F_STEP_SIZE             = 2;
    uint8 public constant F_MOVE_SPEED            = 3;
    uint8 public constant F_MAX_MOVE_DISTANCE     = 4;
    uint8 public constant F_X_BIAS                = 5;
    uint8 public constant F_Y_BIAS                = 6;
    uint8 public constant F_MIN_ROTATION_SPEED    = 7;
    uint8 public constant F_MAX_ROTATION_SPEED    = 8;
    uint8 public constant F_ROTATION_SMOOTHNESS   = 9;
    uint8 public constant F_MAX_ROTATION_ANGLE    = 10;
    uint8 public constant F_BASE_DEFORM_STRENGTH  = 11;
    uint8 public constant F_EXTRA_DEFORM_STRENGTH = 12;
    uint8 public constant F_DEFORM_FREQUENCY      = 13;
    uint8 public constant F_DEFORM_COMPLEXITY     = 14;
    uint8 public constant F_DEFORM_SMOOTHNESS     = 15;
    uint8 public constant F_DRIPPINESS            = 16;
    uint8 public constant F_TIME_SPEED            = 17;
    uint8 public constant F_PERSPECTIVE_DISTANCE  = 18;
    uint8 public constant F_PERSPECTIVE_STRENGTH  = 19;
    uint8 public constant F_BEHAVIOR_CHANGE_TIME  = 20;

    uint8 public constant FIELD_COUNT = 21;
    uint64 public constant MAX_PAGE_SIZE = 500;

    uint8 public constant F_RESET = 255;

    int32 public constant DEFORM_COMPLEXITY_MIN = 10000;
    int32 public constant DEFORM_COMPLEXITY_MAX = 160000;

    struct TuneRecord {
        uint64 slotNumber;
        address by;
        uint8 fieldIdx;
        int32 oldValue;
        int32 newValue;
    }

    event Tuned(
        uint64 tokenId,
        address by,
        uint8 fieldIdx,
        int32 oldValue,
        int32 newValue,
        uint64 slotNumber
    );
    event TuneReset(uint64 tokenId, address by, uint64 slotNumber);
    event DelUpdated(address oldDel, address newDel);

    @payer(payer)
    @space(1024)
    constructor(@mutableSigner payer, address _del) {
        require(_del != address(0));
        del = _del;
    }

    address public del;

    mapping(uint64 => mapping(uint8 => int32)) private _overrides;
    mapping(uint64 => uint32) private _overrideMask;
    mapping(uint64 => TuneRecord[]) private _tuneHistory;
    mapping(uint64 => address) private _lastTunedBy;

    function setDel(@mutableSigner sender, address newDel) external {
        require(newDel != address(0));
        address old = del;
        del = newDel;
        emit DelUpdated(old, newDel);
    }

    function setBaseRadius(@mutableSigner sender, uint64 t, int32 v) external { _set(t, F_BASE_RADIUS, v); }

    function setAspectRatio(@mutableSigner sender, uint64 t, int32 v) external { _set(t, F_ASPECT_RATIO, v); }

    function setStepSize(@mutableSigner sender, uint64 t, int32 v) external { _set(t, F_STEP_SIZE, v); }

    function setMoveSpeed(@mutableSigner sender, uint64 t, int32 v) external { _set(t, F_MOVE_SPEED, v); }

    function setMaxMoveDistance(@mutableSigner sender, uint64 t, int32 v) external { _set(t, F_MAX_MOVE_DISTANCE, v); }

    function setXBias(@mutableSigner sender, uint64 t, int32 v) external { _set(t, F_X_BIAS, v); }

    function setYBias(@mutableSigner sender, uint64 t, int32 v) external { _set(t, F_Y_BIAS, v); }

    function setMinRotationSpeed(@mutableSigner sender, uint64 t, int32 v) external { _set(t, F_MIN_ROTATION_SPEED, v); }

    function setMaxRotationSpeed(@mutableSigner sender, uint64 t, int32 v) external { _set(t, F_MAX_ROTATION_SPEED, v); }

    function setRotationSmoothness(@mutableSigner sender, uint64 t, int32 v) external { _set(t, F_ROTATION_SMOOTHNESS, v); }

    function setMaxRotationAngle(@mutableSigner sender, uint64 t, int32 v) external { _set(t, F_MAX_ROTATION_ANGLE, v); }

    function setBaseDeformStrength(@mutableSigner sender, uint64 t, int32 v) external { _set(t, F_BASE_DEFORM_STRENGTH, v); }

    function setExtraDeformStrength(@mutableSigner sender, uint64 t, int32 v) external { _set(t, F_EXTRA_DEFORM_STRENGTH, v); }

    function setDeformFrequency(@mutableSigner sender, uint64 t, int32 v) external { _set(t, F_DEFORM_FREQUENCY, v); }

    function setDeformSmoothness(@mutableSigner sender, uint64 t, int32 v) external { _set(t, F_DEFORM_SMOOTHNESS, v); }

    function setDrippiness(@mutableSigner sender, uint64 t, int32 v) external { _set(t, F_DRIPPINESS, v); }

    function setTimeSpeed(@mutableSigner sender, uint64 t, int32 v) external { _set(t, F_TIME_SPEED, v); }

    function setPerspectiveDistance(@mutableSigner sender, uint64 t, int32 v) external { _set(t, F_PERSPECTIVE_DISTANCE, v); }

    function setPerspectiveStrength(@mutableSigner sender, uint64 t, int32 v) external { _set(t, F_PERSPECTIVE_STRENGTH, v); }

    function setBehaviorChangeTime(@mutableSigner sender, uint64 t, int32 v) external { _set(t, F_BEHAVIOR_CHANGE_TIME, v); }

    function setDeformComplexity(@mutableSigner sender, uint64 tokenId, int32 newValue) external {
        require(newValue >= DEFORM_COMPLEXITY_MIN && newValue <= DEFORM_COMPLEXITY_MAX);
        _set(tokenId, F_DEFORM_COMPLEXITY, newValue);
    }

    function resetTune(@mutableSigner sender, uint64 tokenId) external {
        uint32 mask = _overrideMask[tokenId];
        if (mask == 0) {
            emit TuneReset(tokenId, tx.accounts.sender.key, block.number);
            return;
        }
        for (uint8 i = 0; i < FIELD_COUNT; i++) {
            if ((mask & (uint32(1) << i)) != 0) {
                delete _overrides[tokenId][i];
            }
        }
        delete _overrideMask[tokenId];
        delete _lastTunedBy[tokenId];
        _tuneHistory[tokenId].push(TuneRecord({
            slotNumber: block.number,
            by: tx.accounts.sender.key,
            fieldIdx: F_RESET,
            oldValue: int32(mask),
            newValue: 0
        }));
        emit TuneReset(tokenId, tx.accounts.sender.key, block.number);
    }

    function isTuned(uint64 tokenId) external view returns (bool) {
        return _overrideMask[tokenId] != 0;
    }

    function lastTunedBy(uint64 tokenId) external view returns (address) {
        return _lastTunedBy[tokenId];
    }

    function overrideMaskOf(uint64 tokenId) external view returns (uint32) {
        return _overrideMask[tokenId];
    }

    function effectiveField(uint64 tokenId, uint8 fieldIdx) external view returns (int32) {
        require(fieldIdx < FIELD_COUNT);
        if ((_overrideMask[tokenId] & (uint32(1) << fieldIdx)) != 0) {
            return _overrides[tokenId][fieldIdx];
        }
        return _defaultFor(tokenId, fieldIdx);
    }

    function effectiveFields(uint64 tokenId) external view returns (int32[21] memory out) {
        uint32 mask = _overrideMask[tokenId];
        for (uint8 i = 0; i < FIELD_COUNT; i++) {
            if ((mask & (uint32(1) << i)) != 0) {
                out[i] = _overrides[tokenId][i];
            } else {
                out[i] = _defaultFor(tokenId, i);
            }
        }
    }

    function getTuneCount(uint64 tokenId) external view returns (uint64) {
        return uint64(_tuneHistory[tokenId].length);
    }

    function getRecentTunes(uint64 tokenId) external view returns (TuneRecord[] memory) {
        TuneRecord[] storage history = _tuneHistory[tokenId];
        uint64 len = uint64(history.length);
        uint64 outLen = len > MAX_PAGE_SIZE ? MAX_PAGE_SIZE : len;
        TuneRecord[] memory out = new TuneRecord[](outLen);
        for (uint64 i = 0; i < outLen; i++) {
            out[i] = history[len - 1 - i];
        }
        return out;
    }

    function getTuneHistoryPage(uint64 tokenId, uint64 start, uint64 count)
        external
        view
        returns (TuneRecord[] memory)
    {
        TuneRecord[] storage history = _tuneHistory[tokenId];
        uint64 len = uint64(history.length);
        if (len == 0) return new TuneRecord[](0);
        require(start < len);
        if (count > MAX_PAGE_SIZE) count = MAX_PAGE_SIZE;
        uint64 end = start + count;
        if (end > len) end = len;
        uint64 outLen = end > start ? end - start : 0;
        TuneRecord[] memory out = new TuneRecord[](outLen);
        for (uint64 i = 0; i < outLen; i++) {
            out[i] = history[start + i];
        }
        return out;
    }

    function _set(uint64 tokenId, uint8 fieldIdx, int32 newValue) internal {
        int32 oldValue;
        uint32 mask = _overrideMask[tokenId];
        if ((mask & (uint32(1) << fieldIdx)) != 0) {
            oldValue = _overrides[tokenId][fieldIdx];
        } else {
            oldValue = _defaultFor(tokenId, fieldIdx);
        }
        _overrides[tokenId][fieldIdx] = newValue;
        _overrideMask[tokenId] = mask | (uint32(1) << fieldIdx);
        _lastTunedBy[tokenId] = tx.accounts.sender.key;
        _tuneHistory[tokenId].push(TuneRecord({
            slotNumber: block.number,
            by: tx.accounts.sender.key,
            fieldIdx: fieldIdx,
            oldValue: oldValue,
            newValue: newValue
        }));
        emit Tuned(tokenId, tx.accounts.sender.key, fieldIdx, oldValue, newValue, block.number);
    }

    function _defaultFor(uint64 tokenId, uint8 fieldIdx) internal pure returns (int32) {
        return 0;
    }

    function _readI32(bytes memory data, uint64 offset) internal pure returns (int32) {
        uint32 u = (uint32(uint8(data[offset]))     << 24) |
                   (uint32(uint8(data[offset + 1])) << 16) |
                   (uint32(uint8(data[offset + 2])) << 8)  |
                    uint32(uint8(data[offset + 3]));
        return int32(u);
    }
}