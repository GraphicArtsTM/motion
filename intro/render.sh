#!/usr/bin/env bash
# macOS / Linux: ./render.sh  (или ./render.sh --4k). Нужен Node.js 20+.
set -e; cd "$(dirname "$0")"
command -v node >/dev/null || { echo "Установите Node.js: https://nodejs.org"; exit 1; }
[ -f node_modules/.ready ] || { npm ci --no-audit --no-fund && touch node_modules/.ready; }
node render.mjs "$@"
