# Historical ReelShift installers and patch sets

Archived 24 December 2026 from the owner's Mac before cleanup. Both the Downloads workspace-update bundle and Desktop installer folder were included: 53 text and source files, 36 unique Git blobs, verified against the local originals. The archive includes original updater commands, Python patch tools, H3 Director components, workspace layout scripts, tests, optional Resolve bridge/plugin source, and optional face-swap files. Runtime state and OS metadata were excluded.

**Do not run these historical updaters against the current app or repository.** They are archival reference material, not the current development source or recommended deployment mechanism. Both `Update ReelShift.command` versions expect the original Frame Bench Standalone 1.5.0 source folder in the October Codex outputs directory, and may use the old installer ZIP as a fallback. Copying those historical sources and applying patch sets can overwrite newer changes.

For future changes, use the canonical `app/` source, the root README build instructions, and `AGENTS.md`. A clean macOS build and replacement/update process have not yet been validated. Retain the current installed app, a recent rollback backup, and the legacy base installer/source if you still need to run the historical updater. Never delete user data as part of cleanup.
