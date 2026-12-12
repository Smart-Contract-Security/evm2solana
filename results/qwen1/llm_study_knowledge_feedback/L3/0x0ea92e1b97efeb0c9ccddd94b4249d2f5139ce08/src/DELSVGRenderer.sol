// SPDX-License-Identifier: MIT

struct TokenStateView {
    address owner;
    uint8 paletteIdx;
    uint8 charSetIdx;
    uint8 behaviourIdx;
    bool tuned;
}

interface IDELDataStore {
    function palettes() external view returns (bytes memory);
    function charSets() external view returns (bytes memory);
    function charSetsOffsets() external view returns (bytes memory);
}

interface IDELTuner {
    function effectiveFields(uint64 tokenId) external view returns (int32[21] memory);
    function lastTunedBy(uint64 tokenId) external view returns (address);
}

library LibString {
    function toString(uint64 value) internal pure returns (string memory) {
        if (value == 0) return "0";
        uint64 temp = value;
        uint64 digits;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(digits);
        while (value != 0) {
            digits -= 1;
            buffer[digits] = bytes1(uint8(48 + uint64(value % 10)));
            value /= 10;
        }
        return string(buffer);
    }

    function toHexString(address addr) internal pure returns (string memory) {
        bytes memory s = new bytes(66);
        s[0] = '0';
        s[1] = 'x';
        for (uint64 i = 0; i < 32; i++) {
            bytes1 b = bytes1(bytes32(addr)[i]);
            uint8 hi = uint8(b) >> 4;
            uint8 lo = uint8(b) & 0x0f;
            s[2 + i * 2] = bytes1(hi < 10 ? hi + 48 : hi + 87);
            s[3 + i * 2] = bytes1(lo < 10 ? lo + 48 : lo + 87);
        }
        return string(s);
    }
}

library DynamicBufferLib {
    struct DynamicBuffer {
        bytes data;
    }

    function p(DynamicBuffer memory buf, bytes memory data) internal pure returns (DynamicBuffer memory ret) {
        bytes memory a = buf.data;
        bytes memory b = data;
        uint64 aLen = uint64(a.length);
        uint64 bLen = uint64(b.length);
        bytes memory result = new bytes(aLen + bLen);
        for (uint64 i = 0; i < aLen; i++) result[i] = a[i];
        for (uint64 i = 0; i < bLen; i++) result[aLen + i] = b[i];
        buf.data = result;
        ret = buf;
    }

    function p(DynamicBuffer memory buf, string memory data) internal pure returns (DynamicBuffer memory ret) {
        return p(buf, bytes(data));
    }
}

library RenderHelpers {
    function utf8Len(uint8 b) internal pure returns (uint64) {
        if (b < 0x80) return 1;
        if (b < 0xE0) return 2;
        if (b < 0xF0) return 3;
        return 4;
    }

    function readU32(bytes memory data, uint64 offset) internal pure returns (uint32) {
        return uint32(uint8(data[offset])) << 24 |
               uint32(uint8(data[offset + 1])) << 16 |
               uint32(uint8(data[offset + 2])) << 8 |
               uint32(uint8(data[offset + 3]));
    }

    function readU16(bytes memory data, uint64 offset) internal pure returns (uint64) {
        return uint64(uint8(data[offset])) << 8 | uint64(uint8(data[offset + 1]));
    }

    function readLengthPrefixed(bytes memory data, uint64 offset) internal pure returns (string memory) {
        uint64 len = readU16(data, offset);
        bytes memory out = new bytes(len);
        for (uint64 i = 0; i < len; i++) {
            out[i] = data[offset + 2 + i];
        }
        return string(out);
    }

    function toHexColor(bytes4 c) internal pure returns (string memory) {
        bytes memory s = new bytes(7);
        s[0] = '#';
        for (uint64 i = 0; i < 3; i++) {
            uint8 b = uint8(c[i]);
            uint8 hi = b >> 4;
            uint8 lo = b & 0x0f;
            s[1 + i * 2] = bytes1(hi < 10 ? hi + 48 : hi + 87);
            s[2 + i * 2] = bytes1(lo < 10 ? lo + 48 : lo + 87);
        }
        return string(s);
    }

    function fix(uint64 v) internal pure returns (string memory) {
        uint64 intPart = v / 10000;
        uint64 fracPart = v % 10000;
        if (fracPart == 0) {
            return LibString.toString(intPart);
        }
        string memory intStr = LibString.toString(intPart);
        string memory fracStr = LibString.toString(fracPart);
        bytes memory fracBytes = bytes(fracStr);
        uint64 padLen = 4 - uint64(fracBytes.length);
        bytes memory padded = new bytes(padLen + fracBytes.length);
        for (uint64 i = 0; i < padLen; i++) padded[i] = '0';
        for (uint64 i = 0; i < fracBytes.length; i++) padded[padLen + i] = fracBytes[i];
        uint64 end = padded.length;
        while (end > 0 && padded[end - 1] == '0') end--;
        bytes memory trimmed = new bytes(end);
        for (uint64 i = 0; i < end; i++) trimmed[i] = padded[i];
        return string.concat(string.concat(intStr, "."), string(trimmed));
    }
}

@program_id("DeLSVGRenderer111111111111111111111111111111")
contract DELSVGRenderer {
    using DynamicBufferLib for DynamicBufferLib.DynamicBuffer;

    uint64 internal constant PALETTE_BYTES = 76;
    uint64 internal constant MAX_VOIDLING  = 12;

    // 30-col × 18-row sphere, packed 4 bits per cell, row-major.
    // Generated by tools/encode-sphere.js with parameters
    //   diameter=30, light=64°, elevation=37°, ambient=0, gamma=1.6
    bytes internal constant SPHERE_DATA =
        hex"00000000007788999aaa000000000000000006677888999aaabbb000000000000556677788999aaabbbbb00000000345566677888999aaabbbbbb0000034445566777888999aaabbbbbb0002334455566777888999aaabbbbbb0023344455566777888999aaaabbbb022233444555667778889999aaaaaba1223334445556667778889999aaaaa122233344455566677788889999999112223334445555666777888899999011222333344455566667778888880011122223334445555666677777770001112222333344455556666677700000111122223333444555556666000000001111222233334444555500000000000011112222333334440000000000000000011122222230000000000";

    uint64 internal constant SPHERE_COLS   = 30;
    uint64 internal constant SPHERE_ROWS   = 18;
    uint64 internal constant SPHERE_STEP_X = 14;
    uint64 internal constant SPHERE_STEP_Y = 24;
    uint64 internal constant SPHERE_X0     = 530;
    uint64 internal constant SPHERE_Y0     = 70;
    uint64 internal constant SPHERE_SHADES = 11;

    /// @account readonly dataStoreAddr
    /// @account readonly tunerAddr
    function svg(uint64 tokenId, TokenStateView calldata v, address dataStoreAddr, address tunerAddr)
        external
        view
        returns (bytes memory)
    {
        IDELDataStore dataStore = IDELDataStore(dataStoreAddr);
        bytes memory palettes = dataStore.palettes();
        bytes memory charSets = dataStore.charSets();
        bytes memory charOffs = dataStore.charSetsOffsets();
        int32[21] memory eff  = IDELTuner(tunerAddr).effectiveFields(tokenId);

        string memory bg = _namedColor(palettes, v.paletteIdx, 0);
        string memory tx = _namedColor(palettes, v.paletteIdx, 4);
        string memory ac = _namedColor(palettes, v.paletteIdx, 2);
        string memory palette = _charSet(charSets, charOffs, v.charSetIdx);

        DynamicBufferLib.DynamicBuffer memory buf;
        buf.p('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1000 1000" font-family="\'Courier New\', Courier, monospace" font-size="22">');
        buf.p('<rect width="1000" height="1000" fill="').p(bytes(bg)).p('"/>');

        // Top-left identity block. Title gets " [TUNED]" suffix when the
        // token has any parameter overrides. A "TUNED BY" row appears
        // only when the token is currently tuned — it shows the most
        // recent address to call a setter (which may differ from the
        // current owner if the token was transferred after tuning).
        buf.p('<text x="54" y="70" fill="').p(bytes(tx)).p('">DEL <tspan fill="').p(bytes(ac)).p('">#').p(bytes(LibString.toString(uint64(tokenId))));
        if (v.tuned) buf.p(" [TUNED]");
        buf.p("</tspan></text>");
        buf.p('<text x="54" y="105" fill="').p(bytes(tx)).p('">OWNER: <tspan fill="').p(bytes(ac)).p('">').p(_shortAddr(v.owner)).p("</tspan></text>");
        if (v.tuned) {
            address lastBy = IDELTuner(tunerAddr).lastTunedBy(tokenId);
            buf.p('<text x="54" y="140" fill="').p(bytes(tx)).p('">TUNED BY: <tspan fill="').p(bytes(ac)).p('">').p(_shortAddr(lastBy)).p("</tspan></text>");
        }

        // Tuple identifiers — visually centered between the (DEL + OWNER) top
        // block (last baseline y=105, or y=140 when TUNED BY is present) and
        // the stat block (first baseline y=440). Three rows at 35 px spacing
        // around the midpoint y=270.
        buf.p('<text x="54" y="235" fill="').p(bytes(tx)).p('">COLOUR PALETTE: <tspan fill="').p(bytes(ac)).p('">').p(bytes(LibString.toString(uint64(v.paletteIdx) + 1))).p("</tspan></text>");
        buf.p('<text x="54" y="270" fill="').p(bytes(tx)).p('">CHARACTER SET: <tspan fill="').p(bytes(ac)).p('">').p(bytes(LibString.toString(uint64(v.charSetIdx) + 1))).p("</tspan></text>");
        buf.p('<text x="54" y="305" fill="').p(bytes(tx)).p('">BEHAVIOUR SET: <tspan fill="').p(bytes(ac)).p('">').p(bytes(LibString.toString(uint64(v.behaviourIdx) + 1))).p("</tspan></text>");

        _sphere(buf, palettes, v.paletteIdx, palette);

        // Stat block — 15 rows covering all 21 numeric fields (a few are
        // grouped on the same row, e.g. X/Y bias). Field indices match
        // BEHAVIOUR_FIELDS in tools/encode-for-solidity.js.
        _row(buf, 440, "BASE RADIUS",         _fixI32(eff[0]),  tx, ac);
        _row(buf, 475, "ASPECT RATIO",        _fixI32(eff[1]),  tx, ac);
        _row(buf, 510, "STEP SIZE",           _fixI32(eff[2]),  tx, ac);
        _row(buf, 545, "MOVE SPEED",          _fixI32(eff[3]),  tx, ac);
        _row(buf, 580, "MAX MOVE DISTANCE",   _fixI32(eff[4]),  tx, ac);
        _row2(buf, 615, "X/Y BIAS",           _fixI32(eff[5]),  _fixI32(eff[6]),  tx, ac);
        _row2(buf, 650, "MIN/MAX ROTATION SPEED", _fixI32(eff[7]), _fixI32(eff[8]), tx, ac);
        _row(buf, 685, "ROTATION SMOOTHNESS", _fixI32(eff[9]),  tx, ac);
        _row(buf, 720, "MAX ROTATION ANGLE",  _fixI32(eff[10]), tx, ac);
        _row2(buf, 755, "BASE/EXTRA DEFORM STRENGTH", _fixI32(eff[11]), _fixI32(eff[12]), tx, ac);
        _row3(buf, 790, "DEFORM FREQUENCY/COMPLEXITY/SMOOTHNESS",
            _fixI32(eff[13]), _fixI32(eff[14]), _fixI32(eff[15]), tx, ac);
        _row(buf, 825, "DRIPPINESS",          _fixI32(eff[16]), tx, ac);
        _row(buf, 860, "TIME SPEED",          _fixI32(eff[17]), tx, ac);
        _row2(buf, 895, "PERSPECTIVE DISTANCE/STRENGTH", _fixI32(eff[18]), _fixI32(eff[19]), tx, ac);
        _row(buf, 930, "BEHAVIOR CHANGE TIME",_fixI32(eff[20]), tx, ac);

        buf.p("</svg>");
        return buf.data;
    }

    // ------------------------------------------------------------- sphere

    function _sphere(
        DynamicBufferLib.DynamicBuffer memory buf,
        bytes memory palettes,
        uint8 paletteIdx,
        string memory palette
    ) internal pure {
        bytes[11] memory tail;
        bytes memory paletteBytes = bytes(palette);
        uint64[11] memory charOff;
        uint64[11] memory charLen;
        _scanCharOffsets(paletteBytes, charOff, charLen);
        for (uint64 s; s < SPHERE_SHADES; s++) {
            DynamicBufferLib.DynamicBuffer memory t;
            t.p('" fill="')
             .p(bytes(RenderHelpers.toHexColor(_voidlingColor(palettes, paletteIdx, s))))
             .p('">')
             .p(_xmlEscape(_sliceFromOffset(paletteBytes, charOff[s], charLen[s])))
             .p('</tspan>');
            tail[s] = t.data;
        }

        bytes[30] memory xStr;
        for (uint64 c; c < SPHERE_COLS; c++) {
            xStr[c] = bytes(LibString.toString(SPHERE_X0 + c * SPHERE_STEP_X));
        }

        bytes memory data = SPHERE_DATA;

        for (uint64 row; row < SPHERE_ROWS; row++) {
            bool rowOpened;
            uint64 rowNibBase = row * SPHERE_COLS;
            for (uint64 col; col < SPHERE_COLS; col++) {
                uint64 nibIdx = rowNibBase + col;
                uint8 packed = uint8(data[nibIdx >> 1]);
                uint8 nibble = (nibIdx & 1) == 0 ? (packed >> 4) : (packed & 0x0f);
                if (nibble == 0) continue;
                if (!rowOpened) {
                    buf.p('<text y="')
                       .p(bytes(LibString.toString(SPHERE_Y0 + row * SPHERE_STEP_Y)))
                       .p('">');
                    rowOpened = true;
                }
                buf.p('<tspan x="').p(xStr[col]).p(tail[nibble - 1]);
            }
            if (rowOpened) buf.p("</text>");
        }
    }

    function _scanCharOffsets(
        bytes memory palette,
        uint64[11] memory offsets,
        uint64[11] memory lens
    ) internal pure {
        uint64 i;
        uint64 chIdx;
        while (i < palette.length && chIdx < SPHERE_SHADES) {
            uint64 cl = RenderHelpers.utf8Len(uint8(palette[i]));
            offsets[chIdx] = i;
            lens[chIdx] = cl;
            i += cl;
            chIdx += 1;
        }
    }

    function _sliceFromOffset(bytes memory src, uint64 offset, uint64 len) internal pure returns (bytes memory out) {
        out = new bytes(len);
        for (uint64 i; i < len; i++) out[i] = src[offset + i];
    }

    // ------------------------------------------------------------- rows

    function _row(
        DynamicBufferLib.DynamicBuffer memory buf,
        uint64 y,
        string memory label,
        string memory val,
        string memory tx_,
        string memory ac
    ) internal pure {
        buf.p('<text x="54" y="').p(bytes(LibString.toString(y))).p('" fill="').p(bytes(tx_)).p('">').p(bytes(label));
        buf.p(': <tspan fill="').p(bytes(ac)).p('">').p(bytes(val)).p("</tspan></text>");
    }

    function _row2(
        DynamicBufferLib.DynamicBuffer memory buf,
        uint64 y,
        string memory label,
        string memory a,
        string memory bb,
        string memory tx_,
        string memory ac
    ) internal pure {
        buf.p('<text x="54" y="').p(bytes(LibString.toString(y))).p('" fill="').p(bytes(tx_)).p('">').p(bytes(label));
        buf.p(': <tspan fill="').p(bytes(ac)).p('">').p(bytes(a)).p("/").p(bytes(bb)).p("</tspan></text>");
    }

    function _row3(
        DynamicBufferLib.DynamicBuffer memory buf,
        uint64 y,
        string memory label,
        string memory a,
        string memory bb,
        string memory c,
        string memory tx_,
        string memory ac
    ) internal pure {
        buf.p('<text x="54" y="').p(bytes(LibString.toString(y))).p('" fill="').p(bytes(tx_)).p('">').p(bytes(label));
        buf.p(': <tspan fill="').p(bytes(ac)).p('">').p(bytes(a)).p("/").p(bytes(bb)).p("/").p(bytes(c)).p("</tspan></text>");
    }

    // ------------------------------------------------------------- helpers

    /// @dev `0x` + first 12 hex chars of an address.
    function _shortAddr(address a) internal pure returns (bytes memory out) {
        bytes memory full = bytes(LibString.toHexString(a));
        out = new bytes(14);
        for (uint64 i; i < 14; i++) out[i] = full[i];
    }

    function _xmlEscape(bytes memory ch) internal pure returns (bytes memory) {
        if (ch.length == 1) {
            bytes1 c = ch[0];
            if (c == "<") return bytes("&lt;");
            if (c == ">") return bytes("&gt;");
            if (c == "&") return bytes("&amp;");
            if (c == "\"") return bytes("&quot;");
            if (c == "'") return bytes("&#39;");
        }
        return ch;
    }

    /// @dev Format a scaled int32 (the contract's standard SCALE=10000 fixed
    /// point) as a human string with sign. Tuned overrides can be negative
    /// for fields like xBias / yBias, so we handle the sign explicitly.
    function _fixI32(int32 v) internal pure returns (string memory) {
        if (v < 0) {
            uint32 mag = uint32(-v);
            return string.concat("-", RenderHelpers.fix(uint64(mag)));
        }
        return RenderHelpers.fix(uint64(uint32(v)));
    }

    function _voidlingColor(bytes memory palettes, uint8 paletteIdx, uint64 charIdx) internal pure returns (bytes4) {
        uint64 off = uint64(paletteIdx) * PALETTE_BYTES + charIdx * 4;
        return bytes4(uint32(RenderHelpers.readU32(palettes, off)));
    }

    function _namedColor(bytes memory palettes, uint8 paletteIdx, uint64 namedIdx) internal pure returns (string memory) {
        uint64 off = uint64(paletteIdx) * PALETTE_BYTES + MAX_VOIDLING * 4 + namedIdx * 4;
        return RenderHelpers.toHexColor(bytes4(uint32(RenderHelpers.readU32(palettes, off))));
    }

    function _charSet(bytes memory charSets, bytes memory charOffs, uint8 idx) internal pure returns (string memory) {
        uint64 off = RenderHelpers.readU16(charOffs, uint64(idx) * 2);
        return RenderHelpers.readLengthPrefixed(charSets, off);
    }
}