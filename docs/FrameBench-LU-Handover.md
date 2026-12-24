# FrameBench — Coding Agent Handover

**Prepared:** 24 December 2026  
**Recipient:** LU (Locally Uncensored) coding agent  
**Project owner:** Dheya (Daniel)  
**Scope:** Continue developing the existing FrameBench standalone macOS application, not a replacement app.

## 1. Read this first

You are taking over an existing personal software project. Your first job is to discover the current implementation on the owner's Mac, establish a working baseline, and preserve existing functionality. Do not begin by rebuilding the project, changing frameworks, or replacing the installed app. The owner has continued developing the application, so treat the live source and installed application as more authoritative than this historical handover.

The latest saved updater available to the previous coding agent was `Update Frame Bench.command`, Library revision 6, dated 21 November 2026. Its contents were reviewed when preparing this handover. The current installed application and complete source tree were not directly inspected in December, and the updater's changes are not proof that they are all installed or currently working.

## 2. Product vision

FrameBench is a standalone, local-first macOS video-frame and image editing workbench. Its core purpose is to bridge ordinary video editing and AI-assisted image editing, particularly Draw Things, making it possible to make precise visual changes to selected frames or an entire shot and reassemble them into useful video deliverables.

The typical workflow:

1. Open a video or still image, including by dragging it into the workspace.
2. Extract frames from the relevant part of a video and navigate the frame filmstrip.
3. Inspect and compare the source frame, replacement/result and relevant editing controls.
4. Edit a frame manually, import an externally edited image, apply a mask, or use a local image-generation/editing model in Draw Things.
5. Test a prompt on one frame, refine it, then apply it to a selected frame range where appropriate.
6. Inspect edited frames for inconsistency, flicker, alignment, identity changes, or failures; repair the necessary frames rather than regenerating everything indiscriminately.
7. Export the edited footage, optionally retaining source audio, timecode and useful edit handles. For Resolve users, optionally export an FCPXML timeline.

FrameBench should remain useful on its own, even when Draw Things is not running. It is not meant to become a full nonlinear video editor or a DaVinci Resolve plugin. The owner explicitly prefers the standalone app; optional file interchange with Resolve is acceptable and useful.

## 3. User environment and working preferences

- MacBook Pro, Apple Silicon M5 Max, 32 GB unified memory, 2 TB SSD (owner-reported configuration; verify locally if performance tuning).
- macOS, Draw Things, DaVinci Resolve Studio 21, Affinity Photo 2, and LTX Desktop are part of the owner's wider workflow.
- Prefer local processing, local models, and offline-capable tools. Do not silently upload frames, prompts, videos, project files or credentials to a cloud service. Any optional external service must be explicit and opt-in.
- Draw Things is the primary existing AI image editing integration. Do not introduce a different workflow engine unless asked.
- Keep the application straightforward and visually organized. The owner values fast workflows, large useful previews, minimal unnecessary chrome, accessible controls and clear feedback. Avoid forcing them to repeatedly enter details the app already knows.
- Changes should work well with actual footage and high-resolution images, not only tiny demonstration files. On 32 GB unified memory, avoid wasteful frame copies and uncontrolled concurrent model calls.
- Do not confuse FrameBench with the separate ReelShift prompt-authoring project. They may complement one another but are distinct applications.

## 4. Where to find the actual project

The last known installed bundle was:

```text
/Applications/Frame Bench.app
```

Historical updater search candidates include:

```text
/Applications/Frame Bench Standalone.app
~/Applications/Frame Bench.app
~/Applications/Frame Bench Standalone.app
```

Known Electron bundle identifier: `com.electron.frame-bench`.

The November updater used the following historical source and package locations. These are starting points for discovery, not guaranteed current paths:

```text
~/Documents/Codex/2026-10-27/referenced-chatgpt-conversation-this-is-an/outputs/Frame Bench Standalone 1.5.0/
  Frame Bench Standalone Source/app/
    index.html
    main.js
    preload.js
    package.json
    python/
    vendor/
    bin/

~/Documents/Codex/2026-10-27/referenced-chatgpt-conversation-this-is-an/outputs/Frame Bench Standalone 1.5.0.zip
```

The packaged app was updated by staging the `.app` bundle in a temporary directory, replacing source resources under `Contents/Resources/app`, applying patch sets, re-signing components and switching it into place with a dated backup. The historical updater does not require Node.js or internet for its update process; a source development build may have different dependencies.

The previous updater lives in the owner's ChatGPT saved files as `Update Frame Bench.command` (revision 6). If the owner supplies it to LU, read it as historical documentation and inspect its embedded patches. Do not execute it as the first action: it may copy an old source baseline over newer changes, touches the installed application and may request administrator authentication.

### Recommended read-only discovery steps

- Confirm which app is installed, which bundle is currently opened, its version/build and bundle ID. Inspect its `Contents/Info.plist` and `Contents/Resources`.
- Locate the editable source project, any Git repository, package scripts, recent commits and working-tree modifications. Determine whether the installed app uses unpacked resources or an archive such as `app.asar`.
- Compare file hashes or diffs of the installed resources and candidate source. Do not assume the historical 1.5.0 source is the latest. The live app may include later patches which are absent from source.
- Locate `package.json`, lockfiles (if present), build scripts, native binaries, data storage and app-specific configuration. Inspect the update/install scripts, but do not run them.
- Identify the actual Draw Things connection configuration and supported methods in `main.js` and `preload.js`. Do not assume port numbers or request schemas.
- Identify the bundled FFmpeg location and verify the architecture and supported export codecs with read-only checks.
- Report the discovered paths, technology stack, actual version, missing components, and differences. Ask the owner which working tree to modify if there are conflicting copies or uncommitted changes.

If the only up-to-date implementation is in the installed bundle, make a separate working copy and reconcile it with source before editing. Never treat a signed installed bundle as the main development directory.

## 5. Architecture from the November updater

| Component | Known or expected responsibility |
|---|---|
| `index.html` | Renderer UI, CSS, JavaScript; frame editor, preview, masks, filmstrip, batch workflows, journal/review and export controls. Historically a large combined file rather than a fully componentized frontend. |
| `main.js` | Electron main process: BrowserWindow and menus, file dialogs, native integrations, Draw Things requests, FFmpeg/export jobs and Resolve timeline export. |
| `preload.js` | Renderer-to-main bridge; inspect actual exposed APIs and IPC contracts before touching either side. The renderer uses `window.drawThingsAPI` in the updater. |
| `package.json` | App metadata, dependencies and build/run entry points. Read actual values instead of guessing commands. |
| `bin/ffmpeg` | Historical bundled FFmpeg binary for local video processing, including export. Check that executable permission and signing are intact. |
| `python/`, `vendor/`, `bin/` | Existing local supporting assets and tools; determine exact functions and dependencies from the real tree. Do not delete them as part of cleanup. |
| IndexedDB / localStorage | Existing persistence for editing/session recovery, checkpoints and settings/recipes. Preserve and verify migrations. |

Do not weaken Electron security to make a feature easier. Keep context isolation and narrowly scoped preload/IPC methods where practical. Validate paths and payloads in the main process; don't expose arbitrary shell execution in the renderer. Use argument arrays, not shell interpolation, when invoking media tools. Avoid arbitrary network access from the renderer.

## 6. Documented development history — preserve and verify

The following capabilities are evidenced by the November updater's embedded patch sets. Their integration status must be verified against the current app.

### Layout and editor

- Compact workspace with a source preview, result/comparison preview, and independent Draw Things controls. The filmstrip, batch tools and export controls should remain accessible without needless scrolling. Layout responds to window size rather than relying on fixed panels alone.
- Open both video and image files; still images should support normal editing workflows such as replacement, comparison and export appropriate to a still.
- Theme selection: Obsidian Violet, Midnight Blue and Black Cherry; selection persisted in `localStorage` key `frameBenchTheme` in historical code.
- Side-by-side comparison, before/after wipe, focus preview (including actual-size/100% zoom), play selected range, and navigation to the next edited or failed frame.
- Frame-by-frame edits, imported results, masking, undo/redo and review state. Preserve existing frame operations and avoid losing image data during layout work.

### Draw Things and batch editing

- Connection status and recheck, positive/negative prompt, strength, seed and working size; model and other settings taken from Draw Things where the existing integration expects them.
- A one-frame test produces a result for review before batch application. Fixed seed is useful for repeatability but cannot guarantee temporal consistency.
- Range processing with progress, cancellation, retry failed frames and clear error messages. Maintain correct source/result associations and do not silently skip failures.
- Saved recipes via `frameBench.drawThingsRecipes` (historical localStorage key). Preserve user-created recipes across versions.
- Known historical bug: Draw Things HTTP 422, `More than one key for Strength specified`. The updater removed duplicate `denoising_strength` from a payload already containing `strength: Number(strength)`. **Do not send both strength aliases.** Verify against the actual server/API instead of reintroducing an alias gratuitously.
- Historical renderer code uses `dtRunOne`, `runDrawThingsBatch`, `dtFrameDataURL`, `dtUpdateButtons` and `window.drawThingsAPI`. Confirm these names and behavior in the current implementation.

### Session recovery and review

- IndexedDB database schema upgraded from v1 to v2 in the workflow patch. Saved versions/checkpoints and session resume were added or improved; code includes `resumeV2`, edit journal/history and dirty-save tracking.
- Undo/redo, edited/failed frame jump actions, saved versions restore and review status.
- Preserve existing persistent data across updates. Test reload/relaunch, migration and recovery using a disposable test profile or backed-up copy before exposing user data to a migration. Never clear databases or settings to fix a rendering bug.

### Shot tools / temporal helpers

- Mask painting/correction and tracking both directions; approved reference frame; transfer its look to neighboring frames or use it when generating with Draw Things.
- Flicker scanning, flagged-frame navigation and retry with Draw Things, color matching, object removal limited to mask, denoise/deblock, and stop/cancel.
- The historical implementations include local image-processing heuristics using canvas/pixel operations, motion matching, neighboring frame observations, registered RGB differences and simple filtering. They should not be marketed as trained AI or guaranteed motion tracking. Test on real frame sequences and clearly flag uncertain tracking/results.
- Functions in the old patch include `trackShot`, `scanShot`, `shotComposite`, `matchShotColor`, `fillShotHole`, `removeShotObject`, `restoreShotFrame`, `applyShotLook` and `editShot`. Prefer incremental quality/performance improvements, retaining the existing feature semantics.

### Export and Resolve interchange

- Lossless intermediate PNG frames submitted to a local FFmpeg export job. Export range modes: edited range, extracted range or whole source clip; include optional handles.
- Preserve source audio if available and selected, correctly trimmed and synchronized with exported frames. Do not invent missing audio or extend it unexpectedly.
- MOV source timecode option, when available; frame rate, including decimal rates, must be handled correctly. Historical ProRes path uses `prores_ks` profile 3. Verify the current list of formats in code.
- Optional 2× Lanczos upscaling: conventional resampling, not AI super-resolution. Preserve intended dimensions/aspect ratio and avoid accidental scaling.
- Known export bug: `Error invoking remote method 'export:begin': Error: Failed to get 'movies' path`. A historical patch uses a safe home-directory fallback if Electron cannot resolve `app.getPath('movies')`. Verify save/cancel behavior and path handling on the user's Mac.
- Optional `Create Resolve timeline (.fcpxml)` generates a file referencing original media and exported patch footage, preserving source portions outside the edited range. This is file interchange, not a live Resolve plugin. Historical implementation is `writeResolveTimeline` in `main.js` and passes conform details to `exportFinish`.
- Test FCPXML import in DaVinci Resolve Studio, including original media paths, precision of edit boundaries, source/patch timecode, audio, rational frame durations, and footage relinking. Confirm that exporting without Resolve interchange still works normally. Do not claim successful actual Resolve import unless tested.

## 7. Development process and safeguards

1. **Inventory and baseline.** Report the authoritative project path. Establish working launch/run/build commands from package metadata. Run existing tests if available. Record issues before making changes.
2. **Make a recoverable checkpoint.** Use the project's Git history if available; preserve uncommitted owner changes. Otherwise take a clearly named source backup. Back up relevant user data before migrations. Do not overwrite or delete existing backups.
3. **Implement small, reviewable changes.** Modify canonical source rather than only patching the installed app. Keep renderer/main/preload contracts aligned. Avoid unnecessary dependency upgrades and large rewrites. If refactoring is worthwhile, do it separately from feature changes.
4. **Test with fixtures and real cases.** Use sample media, not private user footage unless explicitly designated. Include error handling, empty states and cancellation. Verify both still images and video. Don't use fabricated test results.
5. **Package separately.** Build a candidate app in a staging location; launch and verify it. Do not overwrite `/Applications/Frame Bench.app` until the owner approves deployment. Preserve signing and required permissions; never disable Gatekeeper or ask for unnecessary broad access. If administrator interaction is required, let the owner perform it through macOS.
6. **Report exactly what changed.** Provide paths/files changed, test results, build outputs, known limitations, rollback instructions, and any decisions needing owner approval. Do not change the app just because a recommendation was suggested in this document.

## 8. Regression checklist

Use this checklist before declaring a new build ready. Record actual pass, fail, not tested and reason.

- [ ] App launches and displays a usable workspace; resize window without overlapping controls or clipping essential buttons.
- [ ] Open a video and still image via file picker and drag/drop; invalid or missing files produce helpful messages.
- [ ] Extract correct frame range and navigate/select frames; source dimensions and aspect ratio remain correct.
- [ ] Import/edit one frame, compare/wipe, apply result, undo/redo, clear result and switch frames without corruption.
- [ ] Session save and reopen, saved versions, recipes and settings retain existing data.
- [ ] Draw Things disconnected/connected states; one-frame test; correct single strength key; seed and size settings; cancellation; batch progress, failures and retry.
- [ ] Mask correction and tracking; temporal look transfer; flicker/flagged-frame navigation; scan cancellation; mask-limited operations do not alter unselected areas unexpectedly.
- [ ] Export from all applicable range modes; handles bounded correctly; no silent loss of video/audio; cancel does not leave misleading final outputs.
- [ ] Export with no source audio, missing Movies directory, decimal frame rate, unusual aspect ratio and paths containing spaces or Unicode characters.
- [ ] MOV timecode option and 2× upscale work as advertised; normal export unaffected.
- [ ] FCPXML timeline opens in Resolve, preserves intended source and edited sections, and relinks correctly (when Resolve is available).
- [ ] CPU/memory use remains reasonable during long clips; processing can be interrupted without leaving the app unusable.
- [ ] New staged build retains all prior user-facing features and launches without altering user settings unexpectedly.

## 9. Suggested future work (not approved implementation tasks)

Discuss priorities with the owner after the baseline review. These are opportunities, not requirements to implement immediately.

- **Reliability first:** reconcile source vs installed app, establish repeatable packaging, write regression tests, fix currently reproducible errors and avoid accumulating brittle updater patches.
- **Simplify workspace:** group relevant controls by workflow stage, maximize visual working area, reveal advanced settings on demand, and make processing state and next actions obvious. Preserve access to every existing capability.
- **Performance and temporal consistency:** lazy-load frame previews, cache bounded assets, use background workers where useful, and improve shot analysis with measurable quality/performance benchmarks and cancellation.
- **Smarter local assistance:** optional local vision/LLM models might help describe frames, compare source/results, propose editing prompts, detect visible anomalies, and organize shot notes. Keep the user in control of generation and edits.
- **LU integration:** the fact that LU supplies your coding interface does not mean FrameBench needs to integrate with LU runtime. If the owner wants integration later, inspect actual supported local APIs, model availability, privacy behavior, licensing, resources and stability before proposing architecture. Prefer independent, optional provider adapters; do not paste LU source or add mandatory cloud dependencies.

## 10. First instruction to give LU

> Read this handover. You are taking over my existing FrameBench standalone macOS app. Start with a read-only audit. Locate the installed app and current source, identify the real architecture and versions, compare them with the historical handover, and establish a baseline. Tell me exactly where the authoritative source is, which documented features are present, which are missing or broken, what you tested, and your highest-priority recommendations. Do not edit, reinstall, overwrite, delete, upload or perform migrations yet. Ask me before any destructive or deployment action. I want improvements to the existing app, not a rewrite. Keep processing local and preserve the existing Draw Things workflow and standalone design.

---

**Source provenance:** Prior project conversation history and the latest saved `Update Frame Bench.command` (revision 6, modified 21 November 2026, containing 2,510 lines and embedded layout, editor, export, workflow, shot-tools, save-dialog and Resolve-conform patches). The December 2026 live app was not accessed for this handover. All current-state details remain subject to the initial LU audit.
