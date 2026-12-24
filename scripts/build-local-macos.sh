#!/bin/bash
# Build a fresh, locally signed candidate; never replace the installed app or
# delete its data automatically.
set -euo pipefail
cd "$(dirname "$0")/.."
[[ "$(uname -s)" == Darwin && "$(uname -m)" == arm64 ]] || { echo "An Apple Silicon Mac is required." >&2; exit 1; }
command -v npm >/dev/null
(cd app && npm ci --no-audit --no-fund && npm run package:mac-arm64)
app="$PWD/release/ReelShift-darwin-arm64/ReelShift.app"
bash scripts/sign-local-macos.sh "$app"
echo "Verified local candidate: $app"
echo "Quit ReelShift, then move the candidate into Applications using Finder."
