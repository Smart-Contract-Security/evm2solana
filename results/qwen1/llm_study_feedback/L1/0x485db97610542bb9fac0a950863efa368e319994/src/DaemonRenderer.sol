// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "./DaemonToken.sol";

/**
 * @title DAEMONS Renderer
 * @author DAEMONSv4
 * @notice Onchain SVG renderer for frozen and live DAEMON artifacts
 *
 * Website: https://daemons.life
 * Twitter: https://x.com/DAEMONSv4
 *
 * Renders compact 24x24 artifact SVGs directly from packed traits,
 * corruption, aura, and freeze state. The wrapper uses this contract
 * for ERC721 metadata after a holder wraps 1 whole DAEMON.
 */

@program_id("DaemnRndr1111111111111111111111111111111111")
contract DaemonRenderer {
    uint256 public constant CONTRACT_REVISION = 5;

    address private token_address;

    constructor(address daemonToken) {
        token_address = daemonToken;
    }

    function tokenURI(uint256 id, address host, uint256 traits, uint256 corruption, uint256 aura, bool frozen)
        external
        pure
        returns (string memory)
    {
        string memory name = string.concat("DAEMON #", _toString(id));
        string memory image = _svg(traits, corruption, aura, frozen);
        return string.concat(
            "data:application/json;utf8,{\"name\":\"",
            name,
            "\",\"description\":\"ERC20 onchain art object powered by Uniswap v4 hooks.\",\"image\":\"data:image/svg+xml;utf8,",
            image,
            "\",\"attributes\":[{\"trait_type\":\"Host\",\"value\":\"",
            _addressString(host),
            "\"},{\"trait_type\":\"Corruption\",\"value\":\"",
            _toString(corruption),
            "\"},{\"trait_type\":\"Aura\",\"value\":\"",
            _toString(aura),
            "\"},{\"trait_type\":\"Frozen\",\"value\":\"",
            frozen ? "true" : "false",
            "\"}]}"
        );
    }

    function renderLive(address host, uint256 index) external view returns (string memory) {
        DaemonToken tok = DaemonToken(token_address);
        DaemonToken.ArtifactState memory state = tok.getArtifactState(host);
        uint256 traits = tok.deriveArtifactTraits(host, index);
        return _svg(traits, state.corruption, state.aura, false);
    }

    function _svg(uint256 traits, uint256 corruption, uint256 aura, bool frozen) internal pure returns (string memory) {
        uint256 body = traits & 0xff;
        uint256 eyes = (traits >> 8) & 0xff;
        uint256 sigil = (traits >> 16) & 0xff;
        uint256 palette = (traits >> 24) & 0xff;
        string memory c0 = _color((palette + body) % 24);
        string memory c1 = _color((palette + eyes + corruption / 25) % 24);
        string memory c2 = _color((palette + sigil + aura * 3) % 24);
        string memory anim = aura == 0 || frozen
            ? ""
            : "<animate attributeName='opacity' values='0.35;1;0.35' dur='1.6s' repeatCount='indefinite'/>";

        string memory auraRect = "";
        if (aura != 0) {
            auraRect = string.concat(
                "<rect x='2' y='2' width='20' height='20' fill='none' stroke='", c2, "'>", anim, "</rect>"
            );
        }

        string memory bottomColor = frozen ? "#d8d8d8" : c2;

        return string.concat(
            "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24' shape-rendering='crispEdges'>",
            "<rect width='24' height='24' fill='#050505'/>",
            "<rect x='4' y='3' width='16' height='18' fill='",
            c0,
            "'/>",
            "<rect x='7' y='7' width='3' height='3' fill='",
            c1,
            "'/><rect x='14' y='7' width='3' height='3' fill='",
            c1,
            "'/>",
            "<rect x='10' y='12' width='4' height='2' fill='",
            c2,
            "'/>",
            "<rect x='5' y='20' width='14' height='1' fill='",
            bottomColor,
            "'/>",
            auraRect,
            "</svg>"
        );
    }

    function _color(uint256 index) internal pure returns (string memory) {
        string[24] memory colors = [
            "#f5f5f5",
            "#d8ff3d",
            "#39ff88",
            "#39d7ff",
            "#8b5cff",
            "#ff4fd8",
            "#ff4655",
            "#ffa23a",
            "#ffe66d",
            "#93ffed",
            "#c084fc",
            "#fb7185",
            "#94a3b8",
            "#22c55e",
            "#06b6d4",
            "#a3e635",
            "#e879f9",
            "#f97316",
            "#facc15",
            "#2dd4bf",
            "#60a5fa",
            "#f472b6",
            "#e5e7eb",
            "#84cc16"
        ];
        return colors[index % 24];
    }

    function _toString(uint256 value) internal pure returns (string memory) {
        if (value == 0) return "0";
        uint256 temp = value;
        uint256 digits;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(digits);
        while (value != 0) {
            digits -= 1;
            buffer[digits] = bytes1(uint8(48 + uint256(value % 10)));
            value /= 10;
        }
        return string(buffer);
    }

    function _addressString(address account) internal pure returns (string memory) {
        bytes20 value = bytes20(account);
        bytes16 alphabet = "0123456789abcdef";
        bytes memory str = new bytes(42);
        str[0] = "0";
        str[1] = "x";
        for (uint256 i; i < 20; i++) {
            str[2 + i * 2] = alphabet[uint8(value[i] >> 4)];
            str[3 + i * 2] = alphabet[uint8(value[i] & 0x0f)];
        }
        return string(str);
    }
}