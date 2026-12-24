# Changelog

## 2026-12-24 — macOS packaging signature fix

- Identified an incomplete app bundle signature in the first CI package; the downloaded ZIP checksum matched.
- Added local development build and nested ad-hoc signing scripts, with strict signature verification before and after archive extraction in CI.
- Documented the difference between locally built personal-use apps and Developer ID signed/notarized downloads. No security settings or quarantine attributes are changed.
- Confirmed that the JavaScript extractor exited early on the owner’s Mac before a complete bundle was produced. Switching the pinned packager to macOS native ZIP extraction yielded a complete locally signed app; `codesign --verify --deep --strict` reported `valid on disk` and `satisfies its Designated Requirement`.
- Added the verified native extraction approach to the packaging command, with explicit Electron SHA256 and output checks. The owner confirmed successful app launch, then reran the integrated script from a fresh source download and reported `Verified local candidate` with strict signature validation. Export and AI feature testing remain pending.

## 2026-12-24 — GitHub baseline import (ReelShift 1.5.0)

- Imported the current installed ReelShift source, including December renderer/main process updates, optional Resolve interchange, local Draw Things integration, existing Python worker, H3 prompt tools, vendored dependencies and app icon.
- Preserved existing source file bytes; recorded original Git blob hashes and dated baseline provenance.
- Added repository documentation, coding-agent guidance, historical FrameBench handover, and ignore rules.
- Intentionally excluded the bundled FFmpeg executable, user data, AI models, and runtime/build outputs.
- Static JavaScript/Python syntax checks passed. Clean build, live application launch, video export and generation tests pending.
