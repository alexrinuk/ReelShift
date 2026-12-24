# ReelShift coding-agent instructions

- This is the existing standalone macOS application previously named FrameBench. The current source is in `app/`. Preserve its app identity (`com.electron.frame-bench`) and existing data profile (`Frame Bench`) unless the owner explicitly approves a migration.
- Read README.md and the historical handover in docs/; current source is authoritative. The handover predates the December source audit and does not reflect all ReelShift functionality. Prompt-building tools and the H3 Director are in ReelShift itself.
- Owner prioritizes local image/video processing, Apple Silicon, uncluttered workspace, Draw Things, and optional Resolve file/media interchange. Do not turn the app into a Resolve-only plugin or require a cloud service.
- Work on a feature branch from the current development branch. Preserve changes from other agents; do not force push, overwrite uncommitted work, change git history, or make broad rewrites without authorization.
- Keep the renderer/main/preload IPC contracts consistent; preserve context isolation and narrow IPC APIs. Escape inputs, validate files and requests, and avoid arbitrary shell execution.
- Preserve local model configuration, project data, recipes, prompts, checkpoints, and edit history. Never upload private media, runtime databases, tokens, or credentials. Inspect and test migrations in a disposable profile.
- Maintain one-frame tests, batch retry/cancel, masks, review, image and video editing, source audio/timecode, export, optional Resolve interchange, and prompt-authoring features. Do not send duplicate Draw Things strength aliases.
- Keep macOS window maximized to available work area without entering fullscreen; maintain the existing workflow organization.
- Test first, report actual evidence, and only stage a candidate build. Obtain approval before replacing the installed app, changing user data, or deploying releases. Static checks are not a substitute for live app and export tests.
- Update CHANGELOG.md and relevant docs, list limitations, and open a pull request for review.
