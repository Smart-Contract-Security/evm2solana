// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice Holds the immutable config tables as on-chain bytecode constants.
/// Deployed separately so its bytecode doesn't bloat the renderer. Renderers
/// and the tuner call the view functions here to read each table; the calls
/// are cheap STATICCALLs.
contract DELDataStore {
    function behaviourDefaults() external pure returns (bytes memory) { return hex"0000000000000000000000000000000000000000000000000000000000000000"; }
    function charSets() external pure returns (bytes memory) { return hex"0000000000000000000000000000000000000000000000000000000000000000"; }
    function charSetsOffsets() external pure returns (bytes memory) { return hex"0000000000000000000000000000000000000000000000000000000000000000"; }
    function palettes() external pure returns (bytes memory) { return hex"0000000000000000000000000000000000000000000000000000000000000000"; }
    function paletteNames() external pure returns (bytes memory) { return hex"0000000000000000000000000000000000000000000000000000000000000000"; }
    function paletteNamesOffsets() external pure returns (bytes memory) { return hex"0000000000000000000000000000000000000000000000000000000000000000"; }
    function tuples() external pure returns (bytes memory) { return hex"0000000000000000000000000000000000000000000000000000000000000000"; }
    function htmlHead() external pure returns (bytes memory) { return hex"0000000000000000000000000000000000000000000000000000000000000000"; }
    function htmlMid() external pure returns (bytes memory) { return hex"0000000000000000000000000000000000000000000000000000000000000000"; }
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