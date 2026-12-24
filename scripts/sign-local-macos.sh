#!/bin/bash
# Personal development builds only. Ad-hoc signatures are not Developer ID
# signatures and do not make a downloaded app Gatekeeper-approved.
set -euo pipefail
app="${1:?Usage: bash scripts/sign-local-macos.sh path/to/ReelShift.app}"
[[ "$(uname -s)" == Darwin && "$(uname -m)" == arm64 ]] || { echo "Apple Silicon Mac required." >&2; exit 1; }
[[ -f "$app/Contents/Info.plist" && -d "$app/Contents/Frameworks" ]] || { echo "Incomplete application bundle: $app" >&2; exit 1; }
identifier=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$app/Contents/Info.plist")
[[ "$identifier" == com.electron.frame-bench ]]
# Sign real Mach-O files and nested bundles inside out, then the outer app.
# Avoid --deep when signing; use it only to verify the full signature.
while IFS= read -r -d '' item; do
  if [[ -d "$item" ]]; then
    case "$item" in
      *.app|*.framework|*.xpc|*.appex|*.bundle)
        codesign --force --sign - --timestamp=none "$item" ;;
    esac
  elif [[ "$(file -b "$item")" == *Mach-O* ]]; then
    codesign --force --sign - --timestamp=none "$item"
  fi
done < <(find "$app/Contents/Frameworks" -depth \( -type f -o -type d \) -print0)
codesign --force --sign - --timestamp=none "$app"
codesign --verify --deep --strict --verbose=2 "$app"
