// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @dev Shared per-token state struct passed from DEL to the renderers.
/// Just the per-token identity flags — the renderers fetch the 21
/// effective numeric parameters from the tuner contract directly.
struct TokenStateView {
    address owner;
    uint8 charSetIdx;
    uint8 paletteIdx;
    uint8 behaviourIdx;
    bool  tuned;
}

/// @dev SVG renderer interface. The tuner address lets the renderer resolve
/// the per-token effective parameter values (override-if-set else default).
@program_id("DELSVGRenderer1111111111111111111")
interface IDELSVGRenderer {
    @selector([0,0,0,0])
    function svg(uint256 tokenId, TokenStateView memory v, address dataStore, address tuner)
        external
        returns (bytes memory);
}

/// @dev HTML renderer interface — same shape, plus dataChunk for the engine
/// bundle.
@program_id("DELHTMLRenderer111111111111111111")
interface IDELHTMLRenderer {
    @selector([0,0,0,1])
    function html(uint256 tokenId, TokenStateView memory v, address dataStore, address dataChunk, address tuner)
        external
        returns (bytes memory);
}