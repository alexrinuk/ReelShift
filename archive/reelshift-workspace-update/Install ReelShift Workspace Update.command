#!/bin/bash
# Incremental workspace update for the December 5 ReelShift Split Build or later.
# Does not rebuild the app or alter the user's original source tree.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
alert(){ /usr/bin/osascript -e 'on run argv' -e 'display alert "ReelShift Workspace Update" message (item 1 of argv)' -e 'end run' "$1"; }
TARGET=""
for candidate in "/Applications/ReelShift.app" "$HOME/Applications/ReelShift.app" "/Applications/Frame Bench.app" "$HOME/Applications/Frame Bench.app"; do
  if [[ -f "$candidate/Contents/Resources/app/index.html" ]]; then TARGET="$candidate"; break; fi
done
if [[ -z "$TARGET" ]]; then alert "Install the latest ReelShift Split Build update first; no supported app was found."; exit 1; fi
if ! /usr/bin/grep -q 'id="h3Preview"' "$TARGET/Contents/Resources/app/index.html"; then
  alert "Your installed app needs the December 5 Split Build update first. Use Update ReelShift.command from this package, then retry if necessary."; exit 1
fi
if /usr/bin/grep -q 'id="reelshift-workspace-layout-script"' "$TARGET/Contents/Resources/app/index.html"; then
  alert "The workspace update already appears to be installed. Reopen ReelShift."; exit 0
fi
if ! command -v python3 >/dev/null; then alert "Python 3 is required to apply the local update."; exit 1; fi
/usr/bin/osascript -e 'display dialog "ReelShift will launch maximized and receive the streamlined editing and H3 Director layouts. Existing saved work stays in its original profile. The previous app bundle will be kept as a backup. Continue?" buttons {"Cancel","Continue"} default button "Continue" with title "ReelShift Workspace Update"'
/usr/bin/osascript -e 'tell application id "com.electron.frame-bench" to quit' >/dev/null 2>&1 || true
/bin/sleep 2
WORK="$(/usr/bin/mktemp -d)"
trap '/bin/rm -rf "$WORK"' EXIT
STAGED="$WORK/$(basename "$TARGET")"
/usr/bin/ditto "$TARGET" "$STAGED"
if ! python3 "$SCRIPT_DIR/reelshift-h3-director.py" "$STAGED/Contents/Resources/app"; then
  alert "This installed app does not match the expected split Build layout. The original app has not been modified."; exit 1
fi
if ! python3 "$SCRIPT_DIR/reelshift-workspace-layout.py" "$STAGED/Contents/Resources/app"; then
  alert "The installed source does not match the expected workspace. Your original app has not been modified."; exit 1
fi
/usr/bin/xattr -cr "$STAGED" 2>/dev/null || true
if ! /usr/bin/codesign --force --deep --sign - "$STAGED" || ! /usr/bin/codesign --verify --deep --strict "$STAGED"; then
  alert "The staged app could not be signed and verified. The original app has not been modified."; exit 1
fi
BACKUP="$(dirname "$TARGET")/$(basename "$TARGET" .app) Backup $(date '+%Y-%m-%d %H.%M.%S').app"
if ! /usr/bin/osascript - "$STAGED" "$TARGET" "$BACKUP" <<'APPLESCRIPT'
on run argv
  set sourceApp to quoted form of (item 1 of argv)
  set currentApp to quoted form of (item 2 of argv)
  set backupApp to quoted form of (item 3 of argv)
  set swapCommand to "set -eu
source_app=$1
current_app=$2
backup_app=$3
[ -d \"$current_app\" ] && [ ! -e \"$backup_app\" ]
stage=$(/usr/bin/mktemp -d \"$(/usr/bin/dirname \"$current_app\")/.reelshift-director.XXXXXX\")
trap '/bin/rm -rf \"$stage\"' EXIT
/usr/bin/ditto \"$source_app\" \"$stage/updated.app\"
/usr/bin/codesign --verify --deep --strict \"$stage/updated.app\"
/bin/mv \"$current_app\" \"$backup_app\"
if ! /bin/mv -n \"$stage/updated.app\" \"$current_app\" || [ -d \"$stage/updated.app\" ]; then
  if [ -d \"$backup_app\" ] && [ ! -e \"$current_app\" ]; then /bin/mv \"$backup_app\" \"$current_app\"; fi
  exit 1
fi"
  do shell script ("/bin/bash -c " & quoted form of swapCommand & " -- " & sourceApp & " " & currentApp & " " & backupApp) with administrator privileges
end run
APPLESCRIPT
then
  alert "Installation did not finish. Check the backup if the original app is missing."; exit 1
fi
/usr/bin/osascript -e 'display notification "The editing workspace and H3 Director are reorganized." with title "ReelShift updated"'
/usr/bin/open "$TARGET"
