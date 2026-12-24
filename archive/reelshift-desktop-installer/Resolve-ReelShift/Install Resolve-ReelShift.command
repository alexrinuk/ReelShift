#!/bin/bash
set -euo pipefail

base="$(cd "$(dirname "$0")" && pwd)"
app=/Applications/ReelShift.app
resolve='/Library/Application Support/Blackmagic Design/DaVinci Resolve'
plugin=com.danielstudio.reelshift
native="$resolve/Developer/Workflow Integrations/Examples/SamplePromisePlugin/WorkflowIntegration.node"
work="$(mktemp -d)"
trap '/bin/rm -rf "$work"' EXIT

if [[ ! -f "$native" || ! -d "$app" ]]; then
  echo 'This installer needs DaVinci Resolve Studio and /Applications/ReelShift.app.'
  exit 1
fi
if [[ "${1:-}" != --stage-only ]] && { /usr/bin/pgrep -x Resolve >/dev/null || /usr/bin/pgrep -x 'Frame Bench' >/dev/null || /usr/bin/pgrep -x ReelShift >/dev/null; }; then
  echo 'Quit Resolve and ReelShift before installing.'
  exit 1
fi

/bin/mkdir "$work/plugin"
/usr/bin/ditto "$base/$plugin" "$work/plugin"
/bin/cp "$base/return-bridge.js" "$work/plugin/"
/bin/cp "$native" "$work/plugin/WorkflowIntegration.node"
/usr/bin/ditto "$app" "$work/ReelShift.app"
staged="$work/ReelShift.app"
if [[ ! -f "$staged/Contents/Resources/app/resolve-media.js" ]]; then
  /usr/libexec/PlistBuddy -c 'Add :CFBundleDocumentTypes array' \
    -c 'Add :CFBundleDocumentTypes:0 dict' \
    -c 'Add :CFBundleDocumentTypes:0:CFBundleTypeName string ReelShift Source Media' \
    -c 'Add :CFBundleDocumentTypes:0:CFBundleTypeRole string Viewer' \
    -c 'Add :CFBundleDocumentTypes:0:LSHandlerRank string Alternate' \
    -c 'Add :CFBundleDocumentTypes:0:LSItemContentTypes array' \
    -c 'Add :CFBundleDocumentTypes:0:LSItemContentTypes:0 string public.movie' \
    -c 'Add :CFBundleDocumentTypes:0:LSItemContentTypes:1 string public.image' \
    "$staged/Contents/Info.plist"
fi
python3 "$base/patch-app.py" "$staged/Contents/Resources/app"
/usr/bin/codesign --force --deep --sign - "$staged"
/usr/bin/codesign --verify --deep --strict "$staged"
if [[ "${1:-}" == --stage-only ]]; then
  echo 'ReelShift app and Resolve plug-in staged successfully.'
  exit 0
fi

/bin/cat > "$work/install.sh" <<'INSTALL'
set -eu
work=$1
plugins="$2/Workflow Integration Plugins"
target=$plugins/$3
app=/Applications/ReelShift.app
backup=$(/usr/bin/mktemp -d /Applications/.reelshift-resolve.XXXXXX)
stage=$(/usr/bin/mktemp -d "$plugins/.reelshift.XXXXXX")
installed_plugin=0
rollback() {
  if [ "$installed_plugin" -eq 1 ]; then /bin/mv "$target" "$stage/failed"; fi
  if [ -d "$backup/ReelShift.app" ] && [ ! -e "$app" ]; then /bin/mv "$backup/ReelShift.app" "$app"; fi
  if [ -d "$stage/previous" ] && [ ! -e "$target" ]; then /bin/mv "$stage/previous" "$target"; fi
}
trap rollback EXIT
/usr/bin/ditto "$work/ReelShift.app" "$backup/replacement"
/usr/bin/ditto "$work/plugin" "$stage/replacement"
if [ -e "$target" ]; then /bin/mv "$target" "$stage/previous"; fi
/bin/mv "$app" "$backup/ReelShift.app"
/bin/mv "$stage/replacement" "$target"
installed_plugin=1
/bin/mv "$backup/replacement" "$app"
trap - EXIT
/bin/rm -rf "$stage"
/bin/mv -n "$backup" "/Applications/ReelShift Resolve Backup ${backup##*.}"
INSTALL
/usr/bin/sudo /bin/bash "$work/install.sh" "$work" "$resolve" "$plugin"
echo 'Installed. Start Resolve Studio and open Workspace → Workflow Integrations → ReelShift.'
