#!/usr/bin/env bash
set -euo pipefail

TOOLS="$(cd "$(dirname "$0")" && pwd)/.tools"
AGAVE_VER="${AGAVE_VER:-v2.1.21}"

command -v solang >/dev/null || { echo "solang not found"; exit 1; }
solang --version | grep -q 'v0.3.4' || { echo "need solang v0.3.4"; exit 1; }

if ! command -v solana-test-validator >/dev/null && [ ! -x "$TOOLS/solana-release/bin/solana-test-validator" ]; then
  case "$(uname -s)-$(uname -m)" in
    Linux-x86_64)  TARGET="x86_64-unknown-linux-gnu" ;;
    Darwin-x86_64) TARGET="x86_64-apple-darwin" ;;
    Darwin-arm64)  TARGET="aarch64-apple-darwin" ;;
    *) echo "unsupported platform: $(uname -s)-$(uname -m), please install Agave manually"; exit 1 ;;
  esac
  mkdir -p "$TOOLS"
  curl -fL "https://github.com/anza-xyz/agave/releases/download/${AGAVE_VER}/solana-release-${TARGET}.tar.bz2" \
    | tar -xj -C "$TOOLS"
fi

[ -d "$TOOLS/solana-release/bin" ] && export PATH="$TOOLS/solana-release/bin:$PATH"
solang --version
solana --version
solana-test-validator --version
python3 -c "import web3, eth_tester, solcx, solders; print('Python OK:', solders.__version__)"