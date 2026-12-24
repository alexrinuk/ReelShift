# ReelShift — H3 Director contextual examples update

This package adds contextual option help and prompt examples to the H3 Director, whether you are upgrading the December 21 Director release or installing it for the first time from the December 5 Split Build workspace. It keeps the original Library, Classic Builder, camera references, face swap and other existing app functions.

## Install

1. Unzip the entire package; keep the scripts and the `H3-Director` folder together.
2. Quit ReelShift if it is running.
3. Double-click **Install ReelShift Workspace Update.command**. This is the recommended incremental update if you already installed the December 5 Split Build or the December 21 H3 Director update. It preserves the existing Director code, draft, history, templates and Classic Builder; the new layer only adds help. It stages a copy of your installed app, checks the required layout, applies the patch, signs and verifies the staged app, and then swaps it in with a dated backup.
4. If the incremental installer reports that the Split Build update is missing, use **Update ReelShift.command** instead. This is the earlier full updater with the new Director patch appended. It still expects the original local Frame Bench 1.5.0 source/download in the same location as the previous updater.
5. Open ReelShift → prompt workspace → **Build → H3 Director**. Use **Classic Builder** at any time to access the previous workflow.

The incremental installer requires Python 3 and may ask for macOS administrator authorization. It will stop without modifying the installed app if the required anchors are missing or the staged copy cannot be signed. If needed, restore the dated backup app bundle. This package is an update, not a standalone .app download.

## Contextual option help

In the reorganized workspace, use the References, Motion, Camera & look, and Preserve & sound tabs on the left. The live prompt remains on the right.

- Hover over a **?** beside a control to see what its currently selected option means, along with a concrete prompt example. Click to keep the help open; Escape or the close button dismisses it.
- Expand **Compare other options** in the same bubble to see the examples for all alternative choices without changing the selection.
- Enable **Show examples** at the top of Director to see the selected options’ examples inline. The switch is remembered locally, separately from your draft. Checked preservation and constraint options also show their examples.
- The examples are illustrative and never automatically added to the generated prompt. Frame-rate estimates, outcome and history fields have explanatory examples rather than prompt commands.

## Workflow

- Start from a preset or a new draft. Match Picture 1, Picture 2, etc. to the actual reference order in Draw Things. Optional local thumbnails are for orientation during the current session only.
- Select the purpose of each image. Assign a movement-guide image to a particular timeline beat or use automatic middle-beat timing.
- Specify camera movement, physical elevation, rotation, focal-length locks, and the subject's action separately. Add contiguous timeline beats and choose a transition (steady, accelerating, decelerating, or stop).
- Check the total duration and calculated frame estimate. Use the actual frame-count options supported by your Draw Things checkpoint; the estimate is not a model-valid frame-count guarantee.
- Choose natural-text or H3 full-reference prompt format. Resolve reported conflicts, copy the prompt to Draw Things, and supply the actual reference images there.
- After generation, open **Generation feedback & history**, select the outcome and issue tags, enter notes, and optionally attach the generated video (up to 100 MB per run). Save the original run **before** applying suggested corrections. History stores the exact prompt and draft, and can restore a previous draft or play an attached result.
- Export history as JSON for backup or analysis. JSON contains prompt and decision data, not media files. Keep important output videos separately.

The Director is a local prompt composer, not a video generator, path animator, tracking tool, or model parameter editor. Its constraints and fixes are natural-language instructions. Actual model adherence may vary. Feedback is saved locally; fixes are deterministic rule-based suggestions, not automatic model training or cloud AI. No model calls or internet services are added.

## Validation

Passed: JavaScript syntax, Python compilation, shell syntax, clean installation and incremental application to a v1 Director integration fixture with identical result, idempotency, verification that the original Director source is unchanged by the help layer, DOM ID checks, original prompt-engine tests, and coverage of 91 selectable options and controls with nonempty examples.

Limitations: The saved December 5 package contains an update script rather than the complete installed Electron app; the complete macOS application and Draw Things were not available in this environment. A graphical end-to-end test could not run because Chromium's executable was absent. The installation and actual generation still need to be verified on the Mac.
