library Panic {
    uint64 internal constant GENERIC = 0x00;
    uint64 internal constant ASSERT = 0x01;
    uint64 internal constant UNDER_OVERFLOW = 0x11;
    uint64 internal constant DIVISION_BY_ZERO = 0x12;
    uint64 internal constant ENUM_CONVERSION_ERROR = 0x21;
    uint64 internal constant STORAGE_ENCODING_ERROR = 0x22;
    uint64 internal constant EMPTY_ARRAY_POP = 0x31;
    uint64 internal constant ARRAY_OUT_OF_BOUNDS = 0x32;
    uint64 internal constant RESOURCE_ERROR = 0x41;
    uint64 internal constant INVALID_INTERNAL_FUNCTION = 0x51;

    function panic(uint64 code) internal pure {
        require(false);
    }
}