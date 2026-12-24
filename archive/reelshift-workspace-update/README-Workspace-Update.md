# ReelShift — workspace update

This is an incremental update for the December 5 Split Build and the December 21 H3 Director releases. It keeps the existing standalone app code and user data profile. No local project, draft, template, recipe or media processing logic is migrated or deleted.

## Install

1. Extract the entire ZIP and leave its scripts and subfolders together.
2. Save and quit ReelShift.
3. Run **Install ReelShift Workspace Update.command**. The installer checks the staged app's source, upgrades the H3 Director if needed, installs the new layout and normal-window startup sizing, signs and verifies the staged copy, and keeps the prior app bundle as a dated backup.
4. Reopen ReelShift.

If your installed version is older than the December 5 Split Build, the included full **Update ReelShift.command** is the fallback. It expects the original local Frame Bench 1.5.0 source/download in the same location as previous full updates.

The installer is a local shell script, not an Apple-notarized application. macOS may block it until you review the file and choose an individual exception in Privacy & Security. Do not globally disable Gatekeeper.

## What changed

- **Startup:** the normal resizable window fills the usable work area on the display nearest the pointer, excluding the system menu bar and Dock. It does not enter macOS fullscreen or create a fullscreen Space.
- **Editing workspace:** source clip and selected frame are together in the large left workspace, with the frame timeline immediately below. The right inspector groups Result, Draw Things and Batch Edit in separate tabs; existing result actions and AI controls remain available. A new result is revealed automatically except during an active batch. The second clip has a collapsible full-width area under the timeline. Export controls remain in the bottom bar.
- **H3 Director:** References, Motion, Camera & look and Preserve & sound are independent sections, while the live prompt remains alongside. Reference counts and motion duration are shown directly on the tabs. Relevant validation messages offer shortcuts to review the appropriate section. All 91 contextual examples, history, draft and template functionality remain intact.
- The last chosen editing tab, Director section and second-clip expansion state are saved locally. All previous controls are reused rather than recreated; narrow windows stack the main inspector below the editing area.

## Validation

Passed: JavaScript syntax; Python and shell syntax; idempotent integration on the known Split Build/Director fixture; normal work-area sizing; DOM contract tests for moving existing controls, preserving listeners and field values, tool tab switching, result reveal, running status, second-clip collapse and Director navigation; all existing Director engine and contextual-example tests.

Limitation: the cloud test environment does not contain the complete installed Electron application or a working graphical Chromium binary. The fixture is based on the known update source and supplied screenshots. Actual macOS installation and visual/interactive rendering need to be checked on the Mac. The updater stops when required source anchors are missing.
