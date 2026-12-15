// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice Holds the immutable config tables as on-chain bytecode constants.
/// Deployed separately so its bytecode doesn't bloat the renderer. Renderers
/// and the tuner call the view functions here to read each table; the calls
/// are cheap STATICCALLs.
contract DELDataStore {
    bytes private constant BEHAVIOUR_DEFAULTS = hex"";
    bytes private constant CHAR_SETS = hex"";
    bytes private constant CHAR_SETS_OFFSETS = hex"";
    bytes private constant PALETTES = hex"";
    bytes private constant PALETTE_NAMES = hex"";
    bytes private constant PALETTE_NAMES_OFFSETS = hex"";
    bytes private constant TUPLES = hex"";
    bytes private constant HTML_HEAD = hex"";
    bytes private constant HTML_MID = hex"";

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