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

The candidate bundle should be placed under `release/`; inspect and test it before deployment. These build/run commands are derived from the imported package metadata; a clean installation, launch and package build have **not yet been tested**. The currently installed app shares its data profile with development builds, so back up or isolate that profile before launching a test build.

FFmpeg is intentionally not committed as a binary. The app checks `app/bin/ffmpeg`, `/opt/homebrew/bin/ffmpeg`, and `/usr/local/bin/ffmpeg`. For packaging a self-contained build on the owner's machine, the existing compatible executable may be copied locally from the installed app to `app/bin/ffmpeg`; review licensing and signing before redistributing.

## Collaboration

- `main`: baseline / reviewed code. Use `develop` and short-lived feature branches for new work.
- Use pull requests for review, record changes in the changelog, and test on macOS before merging.
- Keep media, generated footage, AI weights, secrets, user sessions, runtime profiles, and build artifacts out of Git.
- Do not change the installed macOS app or migrate user data without explicit approval.
- GitHub stores project source. Image/video processing remains local unless the owner explicitly enables a separate service.

## Baseline validation

All five first-party top-level JavaScript files passed Node syntax checks; both included Python workers parsed; all five non-empty inline script blocks in the renderer passed Node syntax checks. No end-to-end tests, clean dependency install, build, or live generation tests were run as part of the import.
