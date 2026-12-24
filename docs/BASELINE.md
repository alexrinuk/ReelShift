# Baseline verification

Imported from the installed `ReelShift.app` on 24 December 2026. The source code has not been altered by the migration. The historical FrameBench handover is provided separately and is not a claim about current behavior.

The following Git blob SHA-1 values were calculated locally and checked against the corresponding GitHub blobs:

- `app/face-swap-service.js`: `ee2123a0ba45b4c0032435cf4ea43a78ba2f9cf8`
- `app/index.html`: `4954ca06a3a2a5b972711355d6274b1b413d847f`
- `app/main.js`: `41950fd0913751259520107858830a8141a1020a`
- `app/package-lock.json`: `7ec26303c8424cd3feae328be227bf08cfc7f5a2`
- `app/package.json`: `cd2b2b59fe0f24e068b5e192170dd8c77514833d`
- `app/preload.js`: `e17d711e3fee057c99903650ce2a7c76e5c9c8d2`
- `app/python/face_swap_session.py`: `a46a084c541625d1c94d9e7046ffa45bcb7807cf`
- `app/python/face_swap_worker.py`: `0a2f93f73fbb4492b543c8d83f50ce23c39f8d5b`
- `app/python/requirements.txt`: `31a37d31dca915e72094b5b42a91579f89eca563`
- `app/resolve-media.js`: `a039a92bb5e0256508c2f423e63685037b69efcf`
- `app/return-bridge.js`: `8bbac9248b0780d82bc65a18342410f1db840d9f`
- `app/vendor/gif.js`: `2e4d204238c038c4f7b250f992c9e16c224a53d5`
- `app/vendor/gif.worker.js`: `269624e61fd7c8b24f6023221c3b179b9df29527`
- `app/vendor/GIFJS-LICENSE`: `54c0ac48823ea945cb9123dcacf3e0ff5d5dcc49`
- `app/vendor/JSZIP-LICENSE.markdown`: `f8250b37a61862ea61ea9a93d5d423cad395a364`
- `app/vendor/jszip.min.js`: `ff4cfd5e8fdc49176c2d1d409afa897f40be01f4`
- `docs/FrameBench-LU-Handover.md`: `ab4c49b225d13cb6d576f0d7768998aa2cb2b563`
- `electron.icns`: `b4617c22123aaf39d5866c55256c3af0811f75da`

Excluded: `app/bin/ffmpeg` (large executable; local fallback available), runtime data and app bundle wrappers. No source edits, installation, dependency installation, live app launch or media tests were performed. Static JS checks (5 top-level files and 5 nonempty inline scripts) and Python AST parse checks (2 workers) passed.
