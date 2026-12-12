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
        if (code == GENERIC) {
            assert(false);
        } else if (code == ASSERT) {
            assert(false);
        } else if (code == UNDER_OVERFLOW) {
            assert(false);
        } else if (code == DIVISION_BY_ZERO) {
            assert(false);
        } else if (code == ENUM_CONVERSION_ERROR) {
            assert(false);
        } else if (code == STORAGE_ENCODING_ERROR) {
            assert(false);
        } else if (code == EMPTY_ARRAY_POP) {
            assert(false);
        } else if (code == ARRAY_OUT_OF_BOUNDS) {
            assert(false);
        } else if (code == RESOURCE_ERROR) {
            assert(false);
        } else if (code == INVALID_INTERNAL_FUNCTION) {
            assert(false);
        } else {
            assert(false);
        }
    }
}