// SPDX-License-Identifier: MIT
library Math {
    function average(uint64 a, uint64 b) internal pure returns (uint64) {
        return (a & b) + (a ^ b) / 2;
    }

    function sqrt(uint64 y) internal pure returns (uint64 z) {
        if (y > 3) {
            z = y;
            uint64 x = y / 2 + 1;
            while (x < z) {
                z = x;
                x = (y / x + x) / 2;
            }
        } else if (y != 0) {
            z = 1;
        }
    }
}

library Checkpoints {
    struct Trace256 {
        Checkpoint256[] _checkpoints;
    }

    struct Checkpoint256 {
        uint64 _key;
        uint64 _value;
    }

    function push(
        Trace256 storage self,
        uint64 key,
        uint64 value
    ) internal returns (uint64 oldValue, uint64 newValue) {
        return _insert(self._checkpoints, key, value);
    }

    function lowerLookup(Trace256 storage self, uint64 key) internal view returns (uint64) {
        uint64 len = uint64(self._checkpoints.length);
        uint64 pos = _lowerBinaryLookup(self._checkpoints, key, 0, len);
        return pos == len ? 0 : self._checkpoints[pos]._value;
    }

    function upperLookup(Trace256 storage self, uint64 key) internal view returns (uint64) {
        uint64 len = uint64(self._checkpoints.length);
        uint64 pos = _upperBinaryLookup(self._checkpoints, key, 0, len);
        return pos == 0 ? 0 : self._checkpoints[pos - 1]._value;
    }

    function upperLookupRecent(Trace256 storage self, uint64 key) internal view returns (uint64) {
        uint64 len = uint64(self._checkpoints.length);

        uint64 low = 0;
        uint64 high = len;

        if (len > 5) {
            uint64 mid = len - Math.sqrt(len);
            if (key < self._checkpoints[mid]._key) {
                high = mid;
            } else {
                low = mid + 1;
            }
        }

        uint64 pos = _upperBinaryLookup(self._checkpoints, key, low, high);

        return pos == 0 ? 0 : self._checkpoints[pos - 1]._value;
    }

    function latest(Trace256 storage self) internal view returns (uint64) {
        uint64 pos = uint64(self._checkpoints.length);
        return pos == 0 ? 0 : self._checkpoints[pos - 1]._value;
    }

    function latestCheckpoint(Trace256 storage self) internal view returns (bool exists, uint64 _key, uint64 _value) {
        uint64 pos = uint64(self._checkpoints.length);
        if (pos == 0) {
            return (false, 0, 0);
        } else {
            Checkpoint256 storage ckpt = self._checkpoints[pos - 1];
            return (true, ckpt._key, ckpt._value);
        }
    }

    function length(Trace256 storage self) internal view returns (uint64) {
        return uint64(self._checkpoints.length);
    }

    function at(Trace256 storage self, uint32 pos) internal view returns (Checkpoint256 memory) {
        return self._checkpoints[pos];
    }

    function _insert(
        Checkpoint256[] storage self,
        uint64 key,
        uint64 value
    ) private returns (uint64 oldValue, uint64 newValue) {
        uint64 pos = uint64(self.length);

        if (pos > 0) {
            Checkpoint256 storage last = self[pos - 1];
            uint64 lastKey = last._key;
            uint64 lastValue = last._value;

            if (lastKey > key) {
                revert();
            }

            if (lastKey == key) {
                last._value = value;
            } else {
                self.push(Checkpoint256({_key: key, _value: value}));
            }
            return (lastValue, value);
        } else {
            self.push(Checkpoint256({_key: key, _value: value}));
            return (0, value);
        }
    }

    function _upperBinaryLookup(
        Checkpoint256[] storage self,
        uint64 key,
        uint64 low,
        uint64 high
    ) private view returns (uint64) {
        while (low < high) {
            uint64 mid = Math.average(low, high);
            if (self[mid]._key > key) {
                high = mid;
            } else {
                low = mid + 1;
            }
        }
        return high;
    }

    function _lowerBinaryLookup(
        Checkpoint256[] storage self,
        uint64 key,
        uint64 low,
        uint64 high
    ) private view returns (uint64) {
        while (low < high) {
            uint64 mid = Math.average(low, high);
            if (self[mid]._key < key) {
                low = mid + 1;
            } else {
                high = mid;
            }
        }
        return high;
    }

    struct Trace224 {
        Checkpoint224[] _checkpoints;
    }

    struct Checkpoint224 {
        uint32 _key;
        uint64 _value;
    }

    function push(
        Trace224 storage self,
        uint32 key,
        uint64 value
    ) internal returns (uint64 oldValue, uint64 newValue) {
        return _insert(self._checkpoints, key, value);
    }

    function lowerLookup(Trace224 storage self, uint32 key) internal view returns (uint64) {
        uint64 len = uint64(self._checkpoints.length);
        uint64 pos = _lowerBinaryLookup(self._checkpoints, key, 0, len);
        return pos == len ? 0 : self._checkpoints[pos]._value;
    }

    function upperLookup(Trace224 storage self, uint32 key) internal view returns (uint64) {
        uint64 len = uint64(self._checkpoints.length);
        uint64 pos = _upperBinaryLookup(self._checkpoints, key, 0, len);
        return pos == 0 ? 0 : self._checkpoints[pos - 1]._value;
    }

    function upperLookupRecent(Trace224 storage self, uint32 key) internal view returns (uint64) {
        uint64 len = uint64(self._checkpoints.length);

        uint64 low = 0;
        uint64 high = len;

        if (len > 5) {
            uint64 mid = len - Math.sqrt(len);
            if (key < self._checkpoints[mid]._key) {
                high = mid;
            } else {
                low = mid + 1;
            }
        }

        uint64 pos = _upperBinaryLookup(self._checkpoints, key, low, high);

        return pos == 0 ? 0 : self._checkpoints[pos - 1]._value;
    }

    function latest(Trace224 storage self) internal view returns (uint64) {
        uint64 pos = uint64(self._checkpoints.length);
        return pos == 0 ? 0 : self._checkpoints[pos - 1]._value;
    }

    function latestCheckpoint(Trace224 storage self) internal view returns (bool exists, uint32 _key, uint64 _value) {
        uint64 pos = uint64(self._checkpoints.length);
        if (pos == 0) {
            return (false, 0, 0);
        } else {
            Checkpoint224 storage ckpt = self._checkpoints[pos - 1];
            return (true, ckpt._key, ckpt._value);
        }
    }

    function length(Trace224 storage self) internal view returns (uint64) {
        return uint64(self._checkpoints.length);
    }

    function at(Trace224 storage self, uint32 pos) internal view returns (Checkpoint224 memory) {
        return self._checkpoints[pos];
    }

    function _insert(
        Checkpoint224[] storage self,
        uint32 key,
        uint64 value
    ) private returns (uint64 oldValue, uint64 newValue) {
        uint64 pos = uint64(self.length);

        if (pos > 0) {
            Checkpoint224 storage last = self[pos - 1];
            uint32 lastKey = last._key;
            uint64 lastValue = last._value;

            if (lastKey > key) {
                revert();
            }

            if (lastKey == key) {
                last._value = value;
            } else {
                self.push(Checkpoint224({_key: key, _value: value}));
            }
            return (lastValue, value);
        } else {
            self.push(Checkpoint224({_key: key, _value: value}));
            return (0, value);
        }
    }

    function _upperBinaryLookup(
        Checkpoint224[] storage self,
        uint32 key,
        uint64 low,
        uint64 high
    ) private view returns (uint64) {
        while (low < high) {
            uint64 mid = Math.average(low, high);
            if (self[mid]._key > key) {
                high = mid;
            } else {
                low = mid + 1;
            }
        }
        return high;
    }

    function _lowerBinaryLookup(
        Checkpoint224[] storage self,
        uint32 key,
        uint64 low,
        uint64 high
    ) private view returns (uint64) {
        while (low < high) {
            uint64 mid = Math.average(low, high);
            if (self[mid]._key < key) {
                low = mid + 1;
            } else {
                high = mid;
            }
        }
        return high;
    }

    struct Trace208 {
        Checkpoint208[] _checkpoints;
    }

    struct Checkpoint208 {
        uint48 _key;
        uint64 _value;
    }

    function push(
        Trace208 storage self,
        uint48 key,
        uint64 value
    ) internal returns (uint64 oldValue, uint64 newValue) {
        return _insert(self._checkpoints, key, value);
    }

    function lowerLookup(Trace208 storage self, uint48 key) internal view returns (uint64) {
        uint64 len = uint64(self._checkpoints.length);
        uint64 pos = _lowerBinaryLookup(self._checkpoints, key, 0, len);
        return pos == len ? 0 : self._checkpoints[pos]._value;
    }

    function upperLookup(Trace208 storage self, uint48 key) internal view returns (uint64) {
        uint64 len = uint64(self._checkpoints.length);
        uint64 pos = _upperBinaryLookup(self._checkpoints, key, 0, len);
        return pos == 0 ? 0 : self._checkpoints[pos - 1]._value;
    }

    function upperLookupRecent(Trace208 storage self, uint48 key) internal view returns (uint64) {
        uint64 len = uint64(self._checkpoints.length);

        uint64 low = 0;
        uint64 high = len;

        if (len > 5) {
            uint64 mid = len - Math.sqrt(len);
            if (key < self._checkpoints[mid]._key) {
                high = mid;
            } else {
                low = mid + 1;
            }
        }

        uint64 pos = _upperBinaryLookup(self._checkpoints, key, low, high);

        return pos == 0 ? 0 : self._checkpoints[pos - 1]._value;
    }

    function latest(Trace208 storage self) internal view returns (uint64) {
        uint64 pos = uint64(self._checkpoints.length);
        return pos == 0 ? 0 : self._checkpoints[pos - 1]._value;
    }

    function latestCheckpoint(Trace208 storage self) internal view returns (bool exists, uint48 _key, uint64 _value) {
        uint64 pos = uint64(self._checkpoints.length);
        if (pos == 0) {
            return (false, 0, 0);
        } else {
            Checkpoint208 storage ckpt = self._checkpoints[pos - 1];
            return (true, ckpt._key, ckpt._value);
        }
    }

    function length(Trace208 storage self) internal view returns (uint64) {
        return uint64(self._checkpoints.length);
    }

    function at(Trace208 storage self, uint32 pos) internal view returns (Checkpoint208 memory) {
        return self._checkpoints[pos];
    }

    function _insert(
        Checkpoint208[] storage self,
        uint48 key,
        uint64 value
    ) private returns (uint64 oldValue, uint64 newValue) {
        uint64 pos = uint64(self.length);

        if (pos > 0) {
            Checkpoint208 storage last = self[pos - 1];
            uint48 lastKey = last._key;
            uint64 lastValue = last._value;

            if (lastKey > key) {
                revert();
            }

            if (lastKey == key) {
                last._value = value;
            } else {
                self.push(Checkpoint208({_key: key, _value: value}));
            }
            return (lastValue, value);
        } else {
            self.push(Checkpoint208({_key: key, _value: value}));
            return (0, value);
        }
    }

    function _upperBinaryLookup(
        Checkpoint208[] storage self,
        uint48 key,
        uint64 low,
        uint64 high
    ) private view returns (uint64) {
        while (low < high) {
            uint64 mid = Math.average(low, high);
            if (self[mid]._key > key) {
                high = mid;
            } else {
                low = mid + 1;
            }
        }
        return high;
    }

    function _lowerBinaryLookup(
        Checkpoint208[] storage self,
        uint48 key,
        uint64 low,
        uint64 high
    ) private view returns (uint64) {
        while (low < high) {
            uint64 mid = Math.average(low, high);
            if (self[mid]._key < key) {
                low = mid + 1;
            } else {
                high = mid;
            }
        }
        return high;
    }

    struct Trace160 {
        Checkpoint160[] _checkpoints;
    }

    struct Checkpoint160 {
        uint64 _key;
        uint64 _value;
    }

    function push(
        Trace160 storage self,
        uint64 key,
        uint64 value
    ) internal returns (uint64 oldValue, uint64 newValue) {
        return _insert(self._checkpoints, key, value);
    }

    function lowerLookup(Trace160 storage self, uint64 key) internal view returns (uint64) {
        uint64 len = uint64(self._checkpoints.length);
        uint64 pos = _lowerBinaryLookup(self._checkpoints, key, 0, len);
        return pos == len ? 0 : self._checkpoints[pos]._value;
    }

    function upperLookup(Trace160 storage self, uint64 key) internal view returns (uint64) {
        uint64 len = uint64(self._checkpoints.length);
        uint64 pos = _upperBinaryLookup(self._checkpoints, key, 0, len);
        return pos == 0 ? 0 : self._checkpoints[pos - 1]._value;
    }

    function upperLookupRecent(Trace160 storage self, uint64 key) internal view returns (uint64) {
        uint64 len = uint64(self._checkpoints.length);

        uint64 low = 0;
        uint64 high = len;

        if (len > 5) {
            uint64 mid = len - Math.sqrt(len);
            if (key < self._checkpoints[mid]._key) {
                high = mid;
            } else {
                low = mid + 1;
            }
        }

        uint64 pos = _upperBinaryLookup(self._checkpoints, key, low, high);

        return pos == 0 ? 0 : self._checkpoints[pos - 1]._value;
    }

    function latest(Trace160 storage self) internal view returns (uint64) {
        uint64 pos = uint64(self._checkpoints.length);
        return pos == 0 ? 0 : self._checkpoints[pos - 1]._value;
    }

    function latestCheckpoint(Trace160 storage self) internal view returns (bool exists, uint64 _key, uint64 _value) {
        uint64 pos = uint64(self._checkpoints.length);
        if (pos == 0) {
            return (false, 0, 0);
        } else {
            Checkpoint160 storage ckpt = self._checkpoints[pos - 1];
            return (true, ckpt._key, ckpt._value);
        }
    }

    function length(Trace160 storage self) internal view returns (uint64) {
        return uint64(self._checkpoints.length);
    }

    function at(Trace160 storage self, uint32 pos) internal view returns (Checkpoint160 memory) {
        return self._checkpoints[pos];
    }

    function _insert(
        Checkpoint160[] storage self,
        uint64 key,
        uint64 value
    ) private returns (uint64 oldValue, uint64 newValue) {
        uint64 pos = uint64(self.length);

        if (pos > 0) {
            Checkpoint160 storage last = self[pos - 1];
            uint64 lastKey = last._key;
            uint64 lastValue = last._value;

            if (lastKey > key) {
                revert();
            }

            if (lastKey == key) {
                last._value = value;
            } else {
                self.push(Checkpoint160({_key: key, _value: value}));
            }
            return (lastValue, value);
        } else {
            self.push(Checkpoint160({_key: key, _value: value}));
            return (0, value);
        }
    }

    function _upperBinaryLookup(
        Checkpoint160[] storage self,
        uint64 key,
        uint64 low,
        uint64 high
    ) private view returns (uint64) {
        while (low < high) {
            uint64 mid = Math.average(low, high);
            if (self[mid]._key > key) {
                high = mid;
            } else {
                low = mid + 1;
            }
        }
        return high;
    }

    function _lowerBinaryLookup(
        Checkpoint160[] storage self,
        uint64 key,
        uint64 low,
        uint64 high
    ) private view returns (uint64) {
        while (low < high) {
            uint64 mid = Math.average(low, high);
            if (self[mid]._key < key) {
                low = mid + 1;
            } else {
                high = mid;
            }
        }
        return high;
    }
}