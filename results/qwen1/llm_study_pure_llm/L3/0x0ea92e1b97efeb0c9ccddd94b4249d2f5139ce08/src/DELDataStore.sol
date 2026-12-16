// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract DELDataStore {
    bytes constant BEHAVIOUR_DEFAULTS = "";
    bytes constant CHAR_SETS = "";
    bytes constant CHAR_SETS_OFFSETS = "";
    bytes constant PALETTES = "";
    bytes constant PALETTE_NAMES = "";
    bytes constant PALETTE_NAMES_OFFSETS = "";
    bytes constant TUPLES = "";
    bytes constant HTML_HEAD = "";
    bytes constant HTML_MID = "";

    function behaviourDefaults() external pure returns (bytes memory) { return BEHAVIOUR_DEFAULTS; }
    function charSets() external pure returns (bytes memory) { return CHAR_SETS; }
    function charSetsOffsets() external pure returns (bytes memory) { return CHAR_SETS_OFFSETS; }
    function palettes() external pure returns (bytes memory) { return PALETTES; }
    function paletteNames() external pure returns (bytes memory) { return PALETTE_NAMES; }
    function paletteNamesOffsets() external pure returns (bytes memory) { return PALETTE_NAMES_OFFSETS; }
    function tuples() external pure returns (bytes memory) { return TUPLES; }
    function htmlHead() external pure returns (bytes memory) { return HTML_HEAD; }
    function htmlMid() external pure returns (bytes memory) { return HTML_MID; }
}

interface IDELDataStore {
    function behaviourDefaults() external view returns (bytes memory);
    function charSets() external view returns (bytes memory);
    function charSetsOffsets() external view returns (bytes memory);
    function palettes() external view returns (bytes memory);
    function paletteNames() external view returns (bytes memory);
    function paletteNamesOffsets() external view returns (bytes memory);
    function tuples() external view returns (bytes memory);
    function htmlHead() external view returns (bytes memory);
    function htmlMid() external view returns (bytes memory);
}