# Clean build test

The manual-only [Clean Apple Silicon build](../.github/workflows/clean-macos-build.yml) workflow checks a fresh GitHub checkout on a standard arm64 macOS runner. It verifies JS/Python syntax, uses the locked npm dependencies, packages the existing app, checks the bundle identifier and arm64 executable, and uploads a ZIP and checksum for testing. It never installs or changes the app on the owner's Mac.

To run it, open the repository Actions tab, choose **Clean Apple Silicon build**, and select **Run workflow**. GitHub Actions on private repositories draws from included usage and can be charged after that allowance; check billing/usage first. The workflow is manual only, has a 15-minute timeout and retains the artifact for three days.

A successful job is evidence of a clean **package build**, not end-to-end application validation. Download the candidate, verify its checksum, and test on the owner's Mac in a separate location/profile. The application currently uses the existing Frame Bench data profile, so do not launch both copies against the same profile or overwrite settings. Build a disposable-profile option or back up the profile before first launch. FFmpeg is not bundled by this workflow; use a compatible local installation. The candidate is not notarized or a production release.

Before retiring historical installers: verify launch, image/video input, frame editing, H3 Director, Draw Things, FFmpeg video export, Resolve media exchange, session recovery and rollback. Publish a release only after those checks, and retain the installed app and recent backup until then.
