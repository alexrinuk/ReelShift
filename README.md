# ReelShift

Local-first, standalone macOS workbench for frame-by-frame video and AI-assisted image editing. Formerly named FrameBench; the bundle identifier and application-data directory deliberately retain the old name for compatibility.

## Source baseline

This repository was initialized from the installed ReelShift 1.5.0 application at `/Applications/ReelShift.app/Contents/Resources` on 24 December 2026. The main renderer and main process files were last modified 22 December 2026. The imported app files and icon were byte-for-byte verified against the installed source using Git blob hashes. The app was not modified or reinstalled.

## Layout

- `app/index.html`: renderer, frame editing, prompt tools, H3 Director, and workspace.
- `app/main.js`, `app/preload.js`: Electron main process and constrained renderer bridge.
- `app/face-swap-service.js`, `app/python/`: existing optional Python image-processing worker.
- `app/resolve-media.js`, `app/return-bridge.js`: optional Resolve media interchange.
- `app/vendor/`: vendored libraries and their license notices.
- `electron.icns`: app icon.
- `AGENTS.md`: instructions for coding agents; read before making changes.
- `docs/FrameBench-LU-Handover.md`: **historical** handover written before the installed renamed app was inspected. Current source and this README supersede it on names, paths, and current features.

## Development (Apple Silicon Mac)

Prerequisites: supported Node.js/npm, local FFmpeg, and Draw Things when using AI editing features. Optional face-swap features require the existing compatible Python environment. The Python entry point uses `FRAMEBENCH_PYTHON` or defaults to Python 3.12 under /Library/Frameworks.

Clone the private repo after authenticating to GitHub:

```bash
git clone https://github.com/alexrinuk/ReelShift.git
cd ReelShift/app
npm ci
npx electron .
```

The manifest includes an existing Apple Silicon packaging script:

```bash
npm run package:mac-arm64
```

For personal installation, run this from the repository root instead:

```bash
bash scripts/build-local-macos.sh
```

This performs a clean locked dependency install, packages a new Apple Silicon app, ad-hoc signs the nested code and outer bundle, and verifies the complete signature. The packaging command uses macOS `ditto` for the Electron ZIP extraction after verifying the ZIP against the pinned Electron package’s SHA256 checksum. This addresses a silent early exit in the older JavaScript extractor observed on the owner's Mac. The app built with this native extractor workaround passed strict signature verification and the owner confirmed it launched successfully. A subsequent clean run of the integrated build script also reported `Verified local candidate` without manual commands. Export and AI feature testing remain pending. Move the resulting `release/ReelShift-darwin-arm64/ReelShift.app` to Applications only after the checks pass. The script never deletes or replaces an installed app or its profile. To reset the app profile, quit ReelShift and move `~/Library/Application Support/Frame Bench` to Trash using Finder only if its data is disposable.

The GitHub Actions ZIP is for development validation only; an ad-hoc signature is not notarization and does not establish Developer ID trust for an internet download. Do not remove quarantine or disable Gatekeeper. Public/downloadable distribution requires Developer ID signing and Apple notarization. The owner's locally built app launched successfully; export and generation tests remain pending.

FFmpeg is intentionally not committed as a binary. The app checks `app/bin/ffmpeg`, `/opt/homebrew/bin/ffmpeg`, and `/usr/local/bin/ffmpeg`. For packaging a self-contained build on the owner's machine, the existing compatible executable may be copied locally from the installed app to `app/bin/ffmpeg`; review licensing and signing before redistributing.

## Collaboration

- `main`: baseline / reviewed code. Use `develop` and short-lived feature branches for new work.
- Use pull requests for review, record changes in the changelog, and test on macOS before merging.
- Keep media, generated footage, AI weights, secrets, user sessions, runtime profiles, and build artifacts out of Git.
- Do not change the installed macOS app or migrate user data without explicit approval.
- GitHub stores project source. Image/video processing remains local unless the owner explicitly enables a separate service.

## Baseline validation

All five first-party top-level JavaScript files passed Node syntax checks; both included Python workers parsed; all five non-empty inline script blocks in the renderer passed Node syntax checks. No end-to-end tests, clean dependency install, build, or live generation tests were run as part of the import.
