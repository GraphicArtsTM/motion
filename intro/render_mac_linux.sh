#!/bin/bash
# macOS / Linux: bash render_mac_linux.sh        (4K: bash render_mac_linux.sh all --4k)
set -e
cd "$(dirname "$0")"
command -v node >/dev/null || { echo "Нужен Node.js 18+: https://nodejs.org"; exit 1; }
npm install --no-audit --no-fund --loglevel=error
node src/render.js ${@:-all}
