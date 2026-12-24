#!/bin/bash
# Install or update ReelShift — double-click to put the latest source changes into the
# installed app. The original 1.5.0 download can also serve as the base.
# Any existing copy is kept as a dated backup. No Node.js or internet needed.
set -euo pipefail

DIR="$HOME/Documents/Codex/2026-10-27/referenced-chatgpt-conversation-this-is-an/outputs/Frame Bench Standalone 1.5.0"
SRC="$DIR/Frame Bench Standalone Source/app"
ZIP="$DIR/../Frame Bench Standalone 1.5.0.zip"
STAMP="$(date '+%Y-%m-%d %H.%M.%S')"
WORK="$(mktemp -d)"
NEW_APP="$WORK/ReelShift.app"
trap '/bin/rm -rf "$WORK"' EXIT

alert(){ /usr/bin/osascript -e "display alert \"ReelShift update\" message \"$1\""; }

if [[ ! -f "$SRC/index.html" ]]; then alert "The source folder is missing next to this file."; exit 1; fi

# 1. Find the installed app, whatever it is called
TARGET_APP=""
for cand in "/Applications/ReelShift.app" "$HOME/Applications/ReelShift.app" \
  "/Applications/Frame Bench.app" "/Applications/Frame Bench Standalone.app" \
  "$HOME/Applications/Frame Bench.app" "$HOME/Applications/Frame Bench Standalone.app"; do
  if [[ -d "$cand" ]]; then TARGET_APP="$cand"; break; fi
done
if [[ -z "$TARGET_APP" ]]; then
  TARGET_APP="$(/usr/bin/mdfind "kMDItemCFBundleIdentifier == 'com.electron.frame-bench'" 2>/dev/null | grep -v -i -e backup -e '/outputs/' -e '/\.Trash/' -e '/release/' -e '/private/' | grep '\.app$' | head -n 1 || true)"
fi

# 2. Start from the installed app, or from the ready-made 1.5.0 app if none is installed
if [[ -n "$TARGET_APP" && -d "$TARGET_APP" ]]; then
  /usr/bin/ditto "$TARGET_APP" "$NEW_APP"
else
  if [[ ! -f "$ZIP" ]]; then alert "Frame Bench isn't installed and the 1.5.0 download (Frame Bench Standalone 1.5.0.zip) wasn't found next to this folder."; exit 1; fi
  /usr/bin/ditto -x -k "$ZIP" "$WORK/unzipped"
  BASE_APP="$(find "$WORK/unzipped" -maxdepth 3 -name '*.app' -type d | head -n 1)"
  if [[ -z "$BASE_APP" ]]; then alert "Could not find the app inside the 1.5.0 download."; exit 1; fi
  /usr/bin/ditto "$BASE_APP" "$NEW_APP"
  TARGET_APP="/Applications/ReelShift.app"
fi
INSTALL_DIR="$(dirname "$TARGET_APP")"
INSTALL_APP="$INSTALL_DIR/ReelShift.app"
BACKUP_APP="$INSTALL_DIR/$(basename "$TARGET_APP" .app) Backup $STAMP.app"
if [[ "$TARGET_APP" != "$INSTALL_APP" && -e "$INSTALL_APP" ]]; then
  alert "A ReelShift app already occupies the destination."
  exit 1
fi

if [[ "${1:-}" != --stage-only ]]; then
  /usr/bin/osascript -e 'display dialog "ReelShift will be installed. Any current copy is kept as a backup. Quit the app before continuing." buttons {"Cancel", "Continue"} default button "Continue" with title "Install ReelShift"'
  /usr/bin/osascript -e 'tell application id "com.electron.frame-bench" to quit' >/dev/null 2>&1 || true
  /bin/sleep 2
fi

# 3. Copy the latest source files in, then re-sign so macOS accepts the change
DEST="$NEW_APP/Contents/Resources/app"
for item in index.html main.js preload.js package.json python vendor bin; do
  if [[ -e "$SRC/$item" ]]; then
    /bin/rm -rf "$DEST/$item"
    /usr/bin/ditto "$SRC/$item" "$DEST/$item"
  fi
done
# Apply the layout update to the staged copy before touching the installed app.
PATCH_FILE="$WORK/framebench-layout.patch"
/bin/cat > "$PATCH_FILE" <<'FRAMEBENCH_LAYOUT_PATCH'
--- index.html
+++ index.html
@@ -786,7 +786,69 @@
     .prompt-guide-nav{grid-template-columns:1fr 1fr;}
     .prompt-guide-content h3{font-size:21px;}
   }
+
+
+  /* Keep the editing controls in view by giving the previews the remaining height. */
+  main{padding:10px 14px;}
+  .resume-banner{margin-bottom:8px;}
+  .dropzone{flex:1 0 auto;height:auto;min-height:260px;max-height:none;}
+  .workspace{flex:1 0 auto;gap:6px;}
+  .workflow-steps{height:24px;}
+  .step-number{width:19px;height:19px;}
+  .clip-bar{padding:5px 9px;}
+  .clip-preview-wrap{width:120px;flex-basis:120px;gap:2px;}
+  .clip-bar video{width:120px;height:60px;}
+  .compare-row{
+    flex:1 0 auto;
+    grid-template-columns:minmax(0,1fr) minmax(185px,.42fr) minmax(248px,.56fr);
+    align-items:stretch;gap:6px;
+  }
+  .preview-card{padding:8px;}
+  .preview-heading{margin-bottom:5px;}
+  .compare-row .big-preview{flex:1 0 80px;height:0;}
+  .frame-actions,.result-actions{margin-top:6px;}
+  .result-actions button{min-height:27px;padding:5px;}
+  .result-card .hint:empty{display:none;}
+  .dt-box{margin:0;gap:4px;}
+  .dt-box textarea{flex:1 0 auto;min-height:38px;height:38px;resize:none;}
+  .dt-box textarea.dt-neg{min-height:34px;height:34px;}
+  .dt-row input[type=range]{min-width:0;}
+  .dt-row input[type=number],.dt-row select{width:70px;min-height:26px;}
+  .dt-actions button{min-height:27px;padding:5px 7px;}
+  .batch-bar,.filmstrip-wrap,.action-bar,.export-progress{padding:5px 8px;}
+  .batch-bar{gap:4px 9px;}
+  .batch-status{flex-basis:125px;}
+  .batch-range,.batch-actions,.gif-tools,.export-tools{gap:5px;}
+  .batch-range input[type=number],.swap-controls .time-input-wrap input[type=number]{width:53px!important;}
+  .batch-bar button,.swap-controls button,.action-bar button{padding:5px 7px;}
+  .batch-bar button,.batch-bar .field input,.swap-controls button,
+  .swap-controls .field input,.swap-controls select,.export-tools select{min-height:27px;}
+  .batch-bar .field input,.swap-controls .field input,.swap-controls select{padding:4px 6px;}
+  .filmstrip-heading{margin-bottom:3px;}
+  .filmstrip{min-height:0;padding:2px 2px 3px;}
+  .frame-thumb{width:76px;height:43px;}
+  .swap-wrap .filmstrip-heading{align-items:center;}
+  .swap-head-actions button{padding:5px 8px;}
+  .swap-empty{padding:4px 8px;}
+  .swap-controls{gap:4px 8px;margin:0 0 3px;}
+  .swap-group{gap:4px;padding-right:8px;}
+  .swap-controls .field{gap:2px;}
+  .swap-controls .field input[type=number]{width:53px;}
+  .swap-summary{margin:0;}
+  .action-bar,.export-tools{flex-wrap:wrap;}
+  .action-bar{gap:4px 9px;}
+  .export-tools{padding-left:8px;}
+  .export-progress{gap:6px;}
+  .footer-note{margin-top:0;}
 
+  @media(max-width:850px){
+    .compare-row{grid-template-columns:1fr 1fr;}
+    .dt-box{grid-column:1/-1;}
+  }
+  @media(max-width:520px){
+    .compare-row{grid-template-columns:1fr;}
+    .clip-preview-wrap{flex-basis:auto;}
+  }
 </style>
 </head>
 <body>
@@ -976,29 +1038,30 @@
           <button id="clearResultBtn" class="clear-result-button" disabled>Clear</button>
         </div>
         <div class="hint" id="resultHint"></div>
-        <div class="dt-box" id="dtBox">
-          <div class="dt-box-head">
-            <div><span class="section-kicker">DRAW THINGS</span></div>
-            <button type="button" class="dt-conn" id="dtConn" title="Check the connection again">Checking…</button>
-          </div>
-          <label class="dt-l" for="dtPrompt">PROMPT — what the frame should become</label>
-          <textarea id="dtPrompt" placeholder="e.g. same woman, wearing a red silk dress, studio lighting"></textarea>
-          <label class="dt-l" for="dtNegative">NEGATIVE PROMPT — what to avoid</label>
-          <textarea id="dtNegative" class="dt-neg" placeholder="e.g. blurry, distorted face, extra fingers"></textarea>
-          <label class="dt-l" for="dtStrength">HOW MUCH TO CHANGE</label>
-          <div class="dt-row"><input type="range" id="dtStrength" min="0.05" max="1" step="0.05" value="0.45"><span class="dt-val" id="dtStrengthVal">45%</span></div>
-          <div class="dt-scale"><span>Small touch-up</span><span>Completely new</span></div>
-          <div class="dt-row">
-            <label class="dt-l" for="dtSeed">SEED</label><input type="number" id="dtSeed" value="-1" title="-1 = random. Keep a fixed number so a batch of frames looks consistent.">
-            <label class="dt-l" for="dtSize">SIZE</label><select id="dtSize" title="Longest side of the picture Draw Things works on"><option value="768">768</option><option value="1024" selected>1024</option><option value="1536">1536</option></select>
-          </div>
-          <div class="dt-actions">
-            <button id="dtSendBtn" class="primary" disabled>Send frame to Draw Things</button>
-            <button id="dtStopBtn" class="stop-button" disabled>Stop</button>
-          </div>
-          <div class="dt-msg" id="dtMsg">The model, steps and other settings come from whatever is set in Draw Things.</div>
+      </aside>
+
+      <section class="preview-card dt-box" id="dtBox" aria-label="Draw Things">
+        <div class="dt-box-head">
+          <div><span class="section-kicker">DRAW THINGS</span></div>
+          <button type="button" class="dt-conn" id="dtConn" title="Check the connection again">Checking…</button>
         </div>
-      </aside>
+        <label class="dt-l" for="dtPrompt">PROMPT — what the frame should become</label>
+        <textarea id="dtPrompt" placeholder="e.g. same woman, wearing a red silk dress, studio lighting"></textarea>
+        <label class="dt-l" for="dtNegative">NEGATIVE PROMPT — what to avoid</label>
+        <textarea id="dtNegative" class="dt-neg" placeholder="e.g. blurry, distorted face, extra fingers"></textarea>
+        <label class="dt-l" for="dtStrength">HOW MUCH TO CHANGE</label>
+        <div class="dt-row"><input type="range" id="dtStrength" min="0.05" max="1" step="0.05" value="0.45"><span class="dt-val" id="dtStrengthVal">45%</span></div>
+        <div class="dt-scale"><span>Small touch-up</span><span>Completely new</span></div>
+        <div class="dt-row">
+          <label class="dt-l" for="dtSeed">SEED</label><input type="number" id="dtSeed" value="-1" title="-1 = random. Keep a fixed number so a batch of frames looks consistent.">
+          <label class="dt-l" for="dtSize">SIZE</label><select id="dtSize" title="Longest side of the picture Draw Things works on"><option value="768">768</option><option value="1024" selected>1024</option><option value="1536">1536</option></select>
+        </div>
+        <div class="dt-actions">
+          <button id="dtSendBtn" class="primary" disabled>Send frame to Draw Things</button>
+          <button id="dtStopBtn" class="stop-button" disabled>Stop</button>
+        </div>
+        <div class="dt-msg" id="dtMsg">The model, steps and other settings come from whatever is set in Draw Things.</div>
+      </section>
     </div>
 
     <section class="batch-bar" aria-label="Batch edit">
--- main.js
+++ main.js
@@ -1,15 +1,20 @@
-const { app, BrowserWindow, Menu, ipcMain, dialog, shell } = require('electron');
+const { app, BrowserWindow, Menu, ipcMain, dialog, shell, screen } = require('electron');
 const path = require('path');
 const fs = require('fs');
 const os = require('os');
 const { spawn } = require('child_process');
 
 function createWindow(){
+  const { x, y, width, height } = screen.getDisplayNearestPoint(screen.getCursorScreenPoint()).workArea;
+  const windowWidth = Math.min(width, 1600);
+  const windowHeight = Math.min(height, 1080);
   const win = new BrowserWindow({
-    width: 1280,
-    height: 900,
-    minWidth: 960,
-    minHeight: 680,
+    x: x + Math.floor((width - windowWidth) / 2),
+    y: y + Math.floor((height - windowHeight) / 2),
+    width: windowWidth,
+    height: windowHeight,
+    minWidth: Math.min(width, 1000),
+    minHeight: Math.min(height, 720),
     title: 'Frame Bench',
     backgroundColor: '#f4f2ec',
     webPreferences: {
FRAMEBENCH_LAYOUT_PATCH
if /usr/bin/patch -d "$DEST" -p0 -f --dry-run < "$PATCH_FILE" >/dev/null 2>&1; then
  /usr/bin/patch -d "$DEST" -p0 -f < "$PATCH_FILE"
elif ! /usr/bin/patch -d "$DEST" -p0 -f -R --dry-run < "$PATCH_FILE" >/dev/null 2>&1; then
  alert "The layout update does not match this source version. Your installed app was kept."
  exit 1
fi
EDITOR_PATCH="$WORK/framebench-editor.patch"
/bin/cat > "$EDITOR_PATCH" <<'FRAMEBENCH_EDITOR_PATCH'
--- index.html
+++ index.html
@@ -81,21 +81,6 @@
     padding:10px 16px;margin-bottom:10px;font-size:13px;color:var(--text);flex:0 0 auto;
   }
 
-  .dropzone{
-    border:1.5px dashed var(--line);
-    border-radius:10px;
-    padding:56px 20px;
-    text-align:center;
-    color:var(--dim);
-    cursor:pointer;
-    transition:border-color .15s ease, background .15s ease;
-  }
-  .dropzone:hover, .dropzone.drag{
-    border-color:var(--amber-dim);
-    background:rgba(217,130,43,0.06);
-  }
-  .dropzone strong{color:var(--text);font-weight:600;}
-  .dropzone input{display:none;}
 
   .workspace{display:none;}
   .workspace.active{display:flex;flex-direction:column;}
@@ -381,29 +366,7 @@
   .open-clip-button:hover{filter:brightness(1.16);border-color:var(--text);}
   main{width:100%;max-width:none;margin:0;padding:20px 30px 28px;overflow:auto;}
   .resume-banner{border-radius:12px;box-shadow:var(--shadow);margin-bottom:14px;padding:13px 16px;}
-  .dropzone{
-    min-height:500px;height:calc(100vh - 140px);max-height:760px;
-    border:1px solid var(--line);border-radius:18px;background:var(--panel);
-    box-shadow:var(--shadow);display:flex;flex-direction:column;align-items:center;
-    justify-content:center;gap:12px;padding:38px 24px;position:relative;overflow:hidden;
-  }
-  .dropzone::before,.dropzone::after{content:"";position:absolute;border:1px solid var(--line);border-radius:50%;width:430px;height:430px;opacity:.28;pointer-events:none;}
-  .dropzone::before{transform:translate(-54%,-58%);}
-  .dropzone::after{transform:translate(62%,50%);width:300px;height:300px;}
-  .dropzone:hover,.dropzone.drag{border-color:var(--amber);background:var(--panel);}
-  .dropzone>*{position:relative;z-index:1;}
-  .drop-illustration{height:90px;width:132px;display:flex;align-items:center;justify-content:center;gap:7px;margin-bottom:4px;}
-  .drop-illustration span{width:25px;border-radius:8px;background:var(--panel-2);border:1px solid var(--line);box-shadow:var(--shadow);}
-  .drop-illustration span:nth-child(1){height:46px;transform:rotate(-13deg) translateY(7px);}
-  .drop-illustration span:nth-child(2){height:72px;background:var(--amber-dim);border-color:transparent;transform:rotate(2deg);}
-  .drop-illustration span:nth-child(3){height:54px;transform:rotate(12deg) translateY(5px);}
-  .drop-kicker,.section-kicker{font-size:9px;color:var(--dim);font-weight:750;letter-spacing:.14em;}
-  .dropzone strong{font-size:26px;line-height:1.2;letter-spacing:-.04em;font-weight:650;}
-  .drop-copy{font-size:13px;color:var(--dim);text-align:center;}
-  .drop-cta{margin-top:8px;display:inline-flex;align-items:center;gap:14px;background:var(--amber);color:#fffaf6;border-radius:9px;padding:12px 18px;font-size:13px;font-weight:700;box-shadow:0 5px 14px rgba(184,95,59,.16);}
-  .drop-cta span{font-size:17px;}
-  .drop-formats{margin-top:6px;color:var(--text);font-size:10px;font-weight:700;letter-spacing:.07em;}
-  .drop-formats span{color:var(--dim);font-weight:500;letter-spacing:0;margin-left:8px;}
+  .section-kicker{font-size:9px;color:var(--dim);font-weight:750;letter-spacing:.14em;}
   .workspace{gap:12px;}
   .workspace.active{display:flex;}
   .workflow-steps{height:32px;display:flex;align-items:center;gap:10px;flex:0 0 auto;padding:0 4px;}
@@ -599,7 +562,7 @@
   .compare-preview .compare-placeholder{font-size:11px;color:#9c9686;text-align:center;padding:12px;line-height:1.5;}
   #compareBtn.active{background:var(--swap);border-color:var(--swap);color:#fff;}
   #compareApplyOneBtn{background:var(--swap);border-color:var(--swap);color:#fff;}
-  button:focus-visible,input:focus-visible,.dropzone:focus-visible{outline:2px solid var(--amber);outline-offset:2px;}
+  button:focus-visible,input:focus-visible{outline:2px solid var(--amber);outline-offset:2px;}
 
   @media (max-width:1050px){
     .app-header{padding:12px 20px;gap:12px;}
@@ -617,7 +580,6 @@
     .header-actions{width:100%;justify-content:space-between;flex-wrap:wrap;}
     .header-divider{display:none;}
     main{padding:14px 14px 24px;overflow:visible;}
-    .dropzone{height:auto;min-height:390px;}
     .clip-bar{align-items:flex-start;}
     .clip-preview-wrap{width:110px;flex-basis:110px;}
     .clip-bar video{width:110px;}
@@ -791,7 +753,6 @@
   /* Keep the editing controls in view by giving the previews the remaining height. */
   main{padding:10px 14px;}
   .resume-banner{margin-bottom:8px;}
-  .dropzone{flex:1 0 auto;height:auto;min-height:260px;max-height:none;}
   .workspace{flex:1 0 auto;gap:6px;}
   .workflow-steps{height:24px;}
   .step-number{width:19px;height:19px;}
@@ -848,7 +809,62 @@
   @media(max-width:520px){
     .compare-row{grid-template-columns:1fr;}
     .clip-preview-wrap{flex-basis:auto;}
+  }
+
+  :root{
+    color-scheme:dark;
+    --bg:#0e0c13;
+    --panel:#171321;
+    --panel-2:#211b2f;
+    --line:#3a2f4f;
+    --text:#f3eefb;
+    --dim:#b7acc9;
+    --amber:#bb9aff;
+    --amber-dim:#362451;
+    --swap:#83bfff;
+    --danger:#ff899a;
+    --shadow:0 4px 16px #0003;
+    --diagram-ink:var(--text);
+    --diagram-line:var(--dim);
   }
+  :root[data-theme="blue"]{
+    --bg:#080e19;
+    --panel:#111b2b;
+    --panel-2:#19263c;
+    --line:#304562;
+    --text:#ecf4ff;
+    --dim:#a9bdd6;
+    --amber:#8ac4ff;
+    --amber-dim:#1d3b60;
+    --swap:#c2a5ff;
+  }
+  :root[data-theme="pink"]{
+    --bg:#110b12;
+    --panel:#1e1320;
+    --panel-2:#2b1b2e;
+    --line:#4b304f;
+    --text:#fff0fb;
+    --dim:#c9a9c7;
+    --amber:#ff9bce;
+    --amber-dim:#51253f;
+    --swap:#a9a5ff;
+  }
+  .app-header{min-height:58px;padding:8px 14px;gap:8px;}
+  .brand-lockup{min-width:0;}
+  .brand-mark{background:var(--amber-dim);}
+  .header-actions{gap:6px;flex-wrap:wrap;}
+  #themePicker{background:var(--panel-2);color:var(--text);border:1px solid var(--line);
+    border-radius:7px;padding:6px;font:inherit;font-size:11px;}
+  #themePicker:focus-visible{outline:2px solid var(--amber);outline-offset:2px;}
+  button.primary,.open-clip-button,.frame-thumb .ribbon{
+    background:var(--amber);border-color:var(--amber);color:var(--bg);
+  }
+  #compareBtn.active,#wipeBtn.active,#compareApplyOneBtn{color:var(--bg);}
+  .compare-row .big-preview:not(.paste-target){background:var(--bg);}
+  .clip-bar.drag{border-color:var(--amber);background:var(--amber-dim);}
+  .clip-controls-heading .status{overflow-wrap:anywhere;}
+  .export-tools{min-width:0;}
+  .export-tools select{max-width:100%;}
 </style>
 </head>
 <body>
@@ -876,7 +892,12 @@
           <span id="saveHint" class="save-hint"></span>
           <label class="autosave-toggle" title="Save your work automatically every 2 minutes"><input type="checkbox" id="autosaveToggle" checked> Auto-save</label>
         </div>
-        <button id="resetBtn" class="open-clip-button">Open a clip</button>
+        <select id="themePicker" aria-label="Colour theme" title="Colour theme">
+          <option value="violet">Obsidian Violet</option>
+          <option value="blue">Midnight Blue</option>
+          <option value="pink">Black Cherry</option>
+        </select>
+        <button id="resetBtn" class="open-clip-button">Open video or image…</button>
       </div>
     </header>
 <div id="cameraSidebarBackdrop" aria-hidden="true"></div>
@@ -924,37 +945,29 @@
       <button id="resumeBtn" class="primary">Resume</button>
       <button id="discardBtn">Discard</button>
     </div>
-  </div>
-
-  <div class="dropzone" id="dropzone">
-    <div class="drop-illustration" aria-hidden="true"><span></span><span></span><span></span></div>
-    <span class="drop-kicker">A SMALL STUDIO FOR FRAME-BY-FRAME WORK</span>
-    <strong>Make a precise change to your video</strong>
-    <span class="drop-copy">Bring in a short clip or a still image. Your media stays on this Mac.</span>
-    <span class="drop-cta">Choose a clip or image <span aria-hidden="true">↗</span></span>
-    <span class="drop-formats">MP4 · MOV · PNG · JPG <span>or drag a file here</span></span>
-    <input type="file" id="fileInput" accept="video/*,image/*">
   </div>
 
-  <div class="workspace" id="workspace">
+  <input type="file" id="fileInput" accept="video/*,image/*" hidden>
 
+  <div class="workspace active" id="workspace">
+
     <div class="workflow-steps" id="workflowSteps" aria-label="Editing steps">
-      <div class="workflow-step" data-workflow-step="1"><span class="step-number">01</span><span>Choose a clip</span></div>
+      <div class="workflow-step" data-workflow-step="1"><span class="step-number">01</span><span>Open media</span></div>
       <span class="step-connector" aria-hidden="true"></span>
       <div class="workflow-step" data-workflow-step="2"><span class="step-number">02</span><span>Extract &amp; edit</span></div>
       <span class="step-connector" aria-hidden="true"></span>
       <div class="workflow-step" data-workflow-step="3"><span class="step-number">03</span><span>Export</span></div>
     </div>
 
-    <div class="clip-bar">
+    <div class="clip-bar" id="sourceMedia">
       <div class="clip-preview-wrap">
-        <video id="video" controls muted playsinline></video>
+        <video id="video" controls muted playsinline style="visibility:hidden;"></video>
         <span class="clip-preview-label">SOURCE CLIP</span>
       </div>
       <div class="clip-controls">
         <div class="clip-controls-heading">
           <div><span class="section-kicker">CLIP RANGE</span><strong>Choose which frames to work on</strong></div>
-          <div class="status" id="status" role="status" aria-live="polite"></div>
+          <div class="status" id="status" role="status" aria-live="polite">Open a video or image, or drop it here.</div>
         </div>
         <div class="controls">
           <span id="videoOnlyControls" class="video-controls">
@@ -2034,9 +2047,8 @@
 
 </script>
 <script>
-const dropzone = document.getElementById('dropzone');
+const sourceMedia = document.getElementById('sourceMedia');
 const fileInput = document.getElementById('fileInput');
-const workspace = document.getElementById('workspace');
 const video = document.getElementById('video');
 const fpsInput = document.getElementById('fpsInput');
 const videoOnlyControls = document.getElementById('videoOnlyControls');
@@ -2118,13 +2130,11 @@
 
   videoOnlyControls.style.display = '';
   video.style.display = '';
-  resetBtn.textContent = 'Open another clip';
+  video.style.visibility = '';
 
   currentVideoFile = file;
   videoURL = URL.createObjectURL(file);
   video.src = videoURL;
-  workspace.classList.add('active');
-  dropzone.style.display = 'none';
   setWorkflowStep(1);
   frames = [];
   selectedIndex = null;
@@ -2151,8 +2161,6 @@
 // for video frames, so Replace, Face swap, Copy, etc. all work on it as-is.
 function loadImageFile(file){
   currentVideoFile = file;
-  workspace.classList.add('active');
-  dropzone.style.display = 'none';
   setWorkflowStep(2);
   frames = [];
   selectedIndex = null;
@@ -2170,7 +2178,6 @@
   videoOnlyControls.style.display = 'none';
   video.style.display = 'none';
   video.removeAttribute('src');
-  resetBtn.textContent = 'Open another file';
 
   setStatus('Loading image…', true);
 
@@ -2240,15 +2247,32 @@
   setStatus(`Detected ${fps} fps from this clip.`);
 });
 
-dropzone.addEventListener('click', () => fileInput.click());
+const themePicker = document.getElementById('themePicker');
+const savedTheme = localStorage.getItem('frameBenchTheme');
+if (Array.from(themePicker.options).some(option => option.value === savedTheme)) {
+  themePicker.value = savedTheme;
+}
+document.documentElement.dataset.theme = themePicker.value;
+themePicker.addEventListener('change', () => {
+  document.documentElement.dataset.theme = themePicker.value;
+  localStorage.setItem('frameBenchTheme', themePicker.value);
+});
+
+setWorkflowStep(1);
 fileInput.addEventListener('change', e => openFile(e.target.files[0]));
-['dragover','dragenter'].forEach(ev => dropzone.addEventListener(ev, e => {
-  e.preventDefault(); dropzone.classList.add('drag');
-}));
-['dragleave','drop'].forEach(ev => dropzone.addEventListener(ev, e => {
-  e.preventDefault(); dropzone.classList.remove('drag');
-}));
-dropzone.addEventListener('drop', e => openFile(e.dataTransfer.files[0]));
+sourceMedia.addEventListener('dragover', e => {
+  if (!e.dataTransfer.types.includes('Files')) return;
+  e.preventDefault();
+  sourceMedia.classList.add('drag');
+});
+sourceMedia.addEventListener('dragleave', e => {
+  if (!sourceMedia.contains(e.relatedTarget)) sourceMedia.classList.remove('drag');
+});
+sourceMedia.addEventListener('drop', e => {
+  e.preventDefault();
+  sourceMedia.classList.remove('drag');
+  openFile(e.dataTransfer.files[0]);
+});
 
 resetBtn.addEventListener('click', () => {
   fileInput.value = '';
@@ -3182,12 +3206,11 @@
 }
 
 async function resumeSession(record){
+  video.style.visibility = '';
   resumeBanner.style.display = 'none';
   currentVideoFile = record.videoBlob;
   videoURL = URL.createObjectURL(record.videoBlob);
   video.src = videoURL;
-  workspace.classList.add('active');
-  dropzone.style.display = 'none';
   setWorkflowStep(2);
   fpsInput.value = record.fps;
   frames = [];
--- main.js
+++ main.js
@@ -16,7 +16,7 @@
     minWidth: Math.min(width, 1000),
     minHeight: Math.min(height, 720),
     title: 'Frame Bench',
-    backgroundColor: '#f4f2ec',
+    backgroundColor: '#0e0c13',
     webPreferences: {
       contextIsolation: true,
       nodeIntegration: false,
FRAMEBENCH_EDITOR_PATCH
if /usr/bin/patch -d "$DEST" -p0 -f --dry-run < "$EDITOR_PATCH" >/dev/null 2>&1; then
  /usr/bin/patch -d "$DEST" -p0 -f < "$EDITOR_PATCH"
elif ! /usr/bin/patch -d "$DEST" -p0 -f -R --dry-run < "$EDITOR_PATCH" >/dev/null 2>&1; then
  alert "The editor and colour themes could not be applied. Your installed app was kept."
  exit 1
fi
EXPORT_PATCH="$WORK/framebench-export.patch"
/bin/cat > "$EXPORT_PATCH" <<'FRAMEBENCH_EXPORT_PATCH'
--- index.html
+++ index.html
@@ -4294,22 +4294,25 @@
 
 exportExactBtn.addEventListener('click', async () => {
   if(!frames.length || !window.exportAPI || exportJob) return;
-  setWorkflowStep(3);
-  const format = exportFormat.value;
-  const baseName = ((currentVideoFile && currentVideoFile.name) || 'clip').replace(/\.[^.]+$/, '') + ' - Frame Bench';
-  const begin = await window.exportAPI.begin({ suggestedName: baseName, format });
-  if(!begin.ok){ if(!begin.cancelled) setStatus(begin.error); return; }
-  exportJob = begin.jobId;
+  exportExactBtn.disabled = true;
   exportStopped = false;
-  exportExactBtn.disabled = true;
   exportRevealBtn.style.display = 'none';
+  const format = exportFormat.value;
+  const baseName = ((currentVideoFile && currentVideoFile.name) || 'clip').replace(/\.[^.]+$/, '') + ' - Frame Bench';
   const fps = Math.max(1, Math.min(120, Number(fpsInput.value) || 30));
   try{
+    const begin = await window.exportAPI.begin({ suggestedName: baseName, format });
+    if(begin.cancelled) return;
+    if(!begin.ok) throw new Error(begin.error);
+    exportJob = begin.jobId;
+    setWorkflowStep(3);
+    showExportProgress('Step 1 of 2 — preparing frames…', 0);
     // Step 1: hand every frame to the export tool as a lossless PNG.
     for(let i = 0; i < frames.length; i++){
       if(exportStopped) throw new Error('stopped');
       if(i % 4 === 0) showExportProgress(`Step 1 of 2 — preparing frame ${i + 1} of ${frames.length}…`, 0.5 * i / frames.length);
       const blob = await new Promise(res => frames[i].canvas.toBlob(res, 'image/png'));
+      if(!blob) throw new Error('Could not prepare frame ' + (i + 1) + '.');
       await window.exportAPI.frame(exportJob, i, await blob.arrayBuffer());
     }
     // The original clip's sound, trimmed to the same stretch of time.
@@ -4323,6 +4326,7 @@
         audioPath = await window.exportAPI.audioSource(exportJob, await currentVideoFile.arrayBuffer(), ext);
       }
     }
+    if(exportStopped) throw new Error('stopped');
     showExportProgress('Step 2 of 2 — building the video…', 0.5);
     const result = await window.exportAPI.finish({ jobId: exportJob, fps, format, audioPath, audioStart: frames[0].time || 0 });
     if(!result.ok) throw new Error(result.error);
@@ -4332,11 +4336,17 @@
     exportRevealBtn.onclick = () => window.exportAPI.reveal(result.outPath);
     setStatus(`Exported ${name}.`);
   } catch(err){
-    if(exportJob) await window.exportAPI.cancel(exportJob);
-    showExportProgress(err.message === 'stopped' ? 'Export stopped.' : 'Export failed: ' + err.message, 0, true);
+    const message = exportStopped ? 'Export stopped.' : 'Export failed: ' + err.message;
+    setStatus(message);
+    showExportProgress(message, 0, true);
+    if(exportJob){
+      try{ await window.exportAPI.cancel(exportJob); }
+      catch(cleanupError){ console.error('Could not clean up the export', cleanupError); }
+    }
+  } finally {
+    exportJob = null;
+    exportExactBtn.disabled = !frames.length || currentVideoFile?.type?.startsWith('image/');
   }
-  exportJob = null;
-  exportExactBtn.disabled = !frames.length;
 });
 exportCancelBtn.addEventListener('click', () => {
   exportStopped = true;
FRAMEBENCH_EXPORT_PATCH
if /usr/bin/patch -d "$DEST" -p0 -f --dry-run < "$EXPORT_PATCH" >/dev/null 2>&1; then
  /usr/bin/patch -d "$DEST" -p0 -f < "$EXPORT_PATCH"
elif ! /usr/bin/patch -d "$DEST" -p0 -f -R --dry-run < "$EXPORT_PATCH" >/dev/null 2>&1; then
  alert "The video export update could not be applied. Your installed app was kept."
  exit 1
fi
WORKFLOW_PATCH="$WORK/framebench-workflow.patch"
/bin/cat > "$WORKFLOW_PATCH" <<'FRAMEBENCH_WORKFLOW_PATCH'
--- index.html
+++ index.html
@@ -303,9 +303,6 @@
   .action-bar .group{display:flex;flex-direction:column;gap:6px;min-width:200px;}
   .action-bar .group-label{font-size:11px;color:var(--dim);text-transform:uppercase;letter-spacing:.05em;}
 
-  .footer-note{color:var(--dim);font-size:11px;margin-top:6px;line-height:1.5;flex:0 0 auto;}
-  .footer-note summary{cursor:pointer;font-weight:600;color:var(--text);padding:2px 0;}
-  .footer-note p{margin:6px 0 0;}
 
 
   /* Frame Bench 1.2 — a spacious, task-led editing workspace. */
@@ -451,8 +448,6 @@
   .subtle-button:hover{background:var(--panel-2);border-color:var(--line);}
   .export-tools{border-left:1px solid var(--line);padding-left:14px;}
   .export-tools .primary{padding-left:14px;padding-right:14px;}
-  .footer-note{font-size:10px;margin:2px 4px 0;}
-  .footer-note summary{font-size:10px;color:var(--dim);}
   .compare-row{align-items:start;}
   /* --- wipe compare --- */
   .compare-preview.wipe{display:block !important;position:relative;}
@@ -800,7 +795,6 @@
   .action-bar{gap:4px 9px;}
   .export-tools{padding-left:8px;}
   .export-progress{gap:6px;}
-  .footer-note{margin-top:0;}
 
   @media(max-width:850px){
     .compare-row{grid-template-columns:1fr 1fr;}
@@ -865,6 +859,23 @@
   .clip-controls-heading .status{overflow-wrap:anywhere;}
   .export-tools{min-width:0;}
   .export-tools select{max-width:100%;}
+
+  .review-actions{display:flex;align-items:center;gap:5px;flex-wrap:wrap;}
+  .review-actions button,.dt-row button{padding:5px 7px;}
+  .dt-row #dtRecipePicker{width:auto;min-width:0;flex:1;}
+  .frame-thumb[data-review="failed"]{box-shadow:inset 0 0 0 2px var(--danger);}
+  .frame-thumb[data-review="skipped"]{opacity:.68;}
+  .frame-thumb[data-review]::after{content:attr(data-review);position:absolute;bottom:2px;right:2px;background:var(--bg);color:var(--text);font-size:9px;padding:2px 3px;z-index:3;}
+  .feature-dialog{background:var(--panel);color:var(--text);border:1px solid var(--line);border-radius:12px;padding:14px;max-width:94vw;}
+  .feature-dialog::backdrop{background:#000a;}
+  .feature-dialog form,.feature-dialog label{display:flex;gap:8px;align-items:center;}
+  #exportOptions form,#savedVersionList{display:grid;gap:12px;}
+  #savedVersionList{margin-top:10px;}
+  #exportOptions input[type=number]{width:65px;}
+  .preview-dialog{width:94vw;}
+  #previewViewport{height:75vh;overflow:auto;display:flex;background:var(--bg);margin-top:8px;}
+  #reviewCanvas{display:block;flex:none;margin:auto;object-fit:contain;max-width:100%;max-height:100%;}
+  #reviewCanvas.actual-size{max-width:none;max-height:none;}
 </style>
 </head>
 <body>
@@ -889,6 +900,7 @@
         <span class="header-divider" aria-hidden="true"></span>
         <div class="save-control">
           <button id="saveBtn" disabled>Save progress</button>
+          <button id="saveHistoryBtn" title="Restore a recent save">Saved versions…</button>
           <span id="saveHint" class="save-hint"></span>
           <label class="autosave-toggle" title="Save your work automatically every 2 minutes"><input type="checkbox" id="autosaveToggle" checked> Auto-save</label>
         </div>
@@ -1058,6 +1070,11 @@
           <div><span class="section-kicker">DRAW THINGS</span></div>
           <button type="button" class="dt-conn" id="dtConn" title="Check the connection again">Checking…</button>
         </div>
+        <div class="dt-row">
+          <select id="dtRecipePicker" aria-label="Draw Things recipe"><option value="">Recipes…</option></select>
+          <button id="dtRecipeSave">Save recipe</button>
+          <button id="dtRetryBtn" disabled>Retry failed</button>
+        </div>
         <label class="dt-l" for="dtPrompt">PROMPT — what the frame should become</label>
         <textarea id="dtPrompt" placeholder="e.g. same woman, wearing a red silk dress, studio lighting"></textarea>
         <label class="dt-l" for="dtNegative">NEGATIVE PROMPT — what to avoid</label>
@@ -1070,7 +1087,7 @@
           <label class="dt-l" for="dtSize">SIZE</label><select id="dtSize" title="Longest side of the picture Draw Things works on"><option value="768">768</option><option value="1024" selected>1024</option><option value="1536">1536</option></select>
         </div>
         <div class="dt-actions">
-          <button id="dtSendBtn" class="primary" disabled>Send frame to Draw Things</button>
+          <button id="dtSendBtn" class="primary" title="Send a test frame to the Result panel" disabled>Test on one frame</button>
           <button id="dtStopBtn" class="stop-button" disabled>Stop</button>
         </div>
         <div class="dt-msg" id="dtMsg">The model, steps and other settings come from whatever is set in Draw Things.</div>
@@ -1092,6 +1109,7 @@
         <button id="batchRevertBtn" disabled title="Put every frame in the range back to the original">Revert all</button>
         <button id="batchStopBtn" class="stop-button" disabled>Stop</button>
         <button id="batchUndoBtn" disabled>Undo</button>
+        <button id="redoEditBtn" disabled>Redo</button>
       </div>
       <div class="batch-status" id="batchStatus" role="status" aria-live="polite">Choose a range of frames, then pick what to do with them.</div>
       <div class="batch-progress" id="batchProgress"><span></span></div>
@@ -1100,7 +1118,11 @@
     <section class="filmstrip-wrap" aria-label="Extracted frames">
       <div class="filmstrip-heading">
         <div><span class="section-kicker">YOUR CLIP</span><h2>Frames <span class="frame-total" id="frameCount">0</span> <span id="replacedCount" class="replaced-count"></span></h2></div>
-        <span class="filmstrip-help">Select frames with the corner checkbox to include them in a GIF.</span>
+        <div class="review-actions">
+          <button id="nextEditedBtn" disabled>Next edited</button>
+          <button id="nextFailedBtn" disabled>Next failed</button>
+          <button id="focusPreviewBtn" title="Focus preview (P)" disabled>Focus preview</button>
+        </div>
       </div>
       <div class="filmstrip" id="filmstrip"></div>
     </section>
@@ -1159,6 +1181,7 @@
     <div class="action-bar">
       <div class="gif-tools">
         <div><span class="section-kicker">ANIMATED GIF</span><span class="hint" id="gifCountLabel">No frames selected</span></div>
+        <button id="playRangeBtn" title="Play the batch range, or all extracted frames" disabled>Play range</button>
         <button id="clearGifSelectionBtn" class="subtle-button">Clear selection</button>
         <button id="buildGifBtn" disabled>Build GIF</button>
       </div>
@@ -1176,6 +1199,31 @@
     <div class="export-progress" id="exportProgress"><span id="exportProgressText">Exporting…</span><div class="bar"><span id="exportProgressBar"></span></div><button id="exportCancelBtn">Stop</button><button id="exportRevealBtn" style="display:none;">Show in Finder</button></div>
 
   </div>
+
+  <dialog id="previewDialog" class="feature-dialog preview-dialog" aria-label="Frame preview">
+    <form method="dialog" class="review-actions">
+      <button type="button" id="previewZoom">100% zoom</button>
+      <button type="button" id="previewWipe">Before / after</button>
+      <input id="previewSplit" type="range" min="0" max="100" value="50" aria-label="Before and after split" hidden>
+      <output id="previewReadout"></output>
+      <button>Close</button>
+    </form>
+    <div id="previewViewport"><canvas id="reviewCanvas"></canvas></div>
+  </dialog>
+  <dialog id="savedVersions" class="feature-dialog" aria-label="Saved versions">
+    <form method="dialog"><button>Close</button></form>
+    <div id="savedVersionList"></div>
+  </dialog>
+  <dialog id="exportOptions" class="feature-dialog" aria-label="Video export settings">
+    <form method="dialog">
+      <label>Export <select id="exportScope"><option value="edited">Edited range</option><option value="extracted" selected>Extracted range</option><option value="whole">Whole source clip</option></select></label>
+      <label>Handles per side <input id="exportHandles" type="number" min="0" max="120" value="0"></label>
+      <label><input id="exportAudio" type="checkbox" checked> Keep original audio if present</label>
+      <label><input id="exportTimecode" type="checkbox" checked> Include source timecode if available (MOV)</label>
+      <output id="exportSummary"></output>
+      <div class="review-actions"><button value="cancel">Cancel</button><button value="save" class="primary">Choose save location…</button></div>
+    </form>
+  </dialog>
 
   <div class="mask-backdrop" id="maskBackdrop" role="dialog" aria-modal="true" aria-labelledby="maskTitle">
     <div class="mask-dialog">
@@ -1216,10 +1264,6 @@
     </div>
   </div>
 
-  <details class="footer-note">
-    <summary>How it works</summary>
-    <p>Extracting steps through the video at your chosen frame rate and captures each frame to a canvas in memory. Replacing a frame draws an image over that one canvas only — either a file you choose, or something you paste into the Result box after generating it in another app (nothing here talks to Draw Things or any AI service automatically). Rebuilding plays the frames back onto a hidden canvas and records that with your browser's built-in recorder, saved as a .webm file (if your browser supports recording straight to .mp4, that's offered too). Everything happens locally on your Mac — no files leave this tab.</p>
-  </details>
 
 </main>
 
@@ -2122,7 +2166,7 @@
 }
 
 function openFile(file){
-  if(!file) return;
+  if(!file || (typeof exportJob !== 'undefined' && exportJob) || (typeof batchRunning !== 'undefined' && batchRunning)) return;
   if(file.type && file.type.startsWith('image/')){
     loadImageFile(file);
     return;
@@ -2354,6 +2398,7 @@
   const n = frames.filter(f => f.replaced).length;
   replacedCountEl.textContent = n > 0 ? `· ${n} replaced` : '';
   if(window.frameBenchBatchReady && !batchRunning) updateBatchPlan();
+  if(window.frameBenchReviewReady) updateEditButtons();
 }
 
 function ribbonLabel(f){
@@ -2411,6 +2456,7 @@
 }
 
 function updateSelectedPanel(){
+  if(window.frameBenchReviewReady) updateEditButtons();
   copyFrameBtn.disabled = selectedIndex === null;
   savePngBtn.disabled = selectedIndex === null;
   faceSwapBtn.disabled = selectedIndex === null;
@@ -2621,16 +2667,19 @@
 
 revertBtn.addEventListener('click', () => {
   if(selectedIndex === null) return;
-  const f = frames[selectedIndex];
+  const index = selectedIndex;
+  const f = frames[index];
   if(!f.replaced) return;
   const img = new Image();
   img.onload = () => {
+    if(frames[index] !== f) return;
+    rememberEdit([snapshotFrame(index)]);
     const ctx = f.canvas.getContext('2d');
     ctx.clearRect(0,0,f.canvas.width, f.canvas.height);
     ctx.drawImage(img, 0, 0, f.canvas.width, f.canvas.height);
     f.replaced = false;
     f.method = null;
-    const thumb = filmstrip.children[selectedIndex];
+    const thumb = filmstrip.children[index];
     thumb.classList.remove('replaced');
     thumb.querySelector('img').src = f.originalDataURL;
     updateSelectedPanel();
@@ -2640,6 +2689,7 @@
 });
 
 function applyImageToFrame(img, index, method){
+  rememberEdit([snapshotFrame(index)]);
   const f = frames[index];
   const ctx = f.canvas.getContext('2d');
   ctx.clearRect(0, 0, f.canvas.width, f.canvas.height);
@@ -2932,8 +2982,8 @@
 
 function openDB2(){
   return new Promise((resolve, reject) => {
-    const req = indexedDB.open(DB2_NAME, 1);
-    req.onupgradeneeded = () => { ['meta', 'media', 'edits'].forEach(n => { if(!req.result.objectStoreNames.contains(n)) req.result.createObjectStore(n); }); };
+    const req = indexedDB.open(DB2_NAME, 2);
+    req.onupgradeneeded = () => { ['meta', 'media', 'edits', 'history'].forEach(n => { if(!req.result.objectStoreNames.contains(n)) req.result.createObjectStore(n); }); };
     req.onsuccess = () => resolve(req.result);
     req.onerror = () => reject(req.error);
   });
@@ -3042,6 +3092,13 @@
       tx.objectStore('meta').put(meta, 'current');
     });
     savedMediaMain = currentVideoFile; savedMediaSwap = sw; savedFramesRef = framesRef;
+    const savedEdits = await idbAllEntries(db, 'edits');
+    const previous = await idbAllEntries(db, 'history');
+    await idbWrite(db, ['history'], tx => {
+      const history = tx.objectStore('history');
+      history.put({ meta, mainFile: savedMediaMain, swapFile: sw, edits: savedEdits }, meta.savedAt);
+      previous.slice(0, Math.max(0, previous.length - 2)).forEach(([key]) => history.delete(key));
+    });
     window.frameBenchMetaDirty = false;
     lastSavedAt = Date.now();
     updateSaveHint();
@@ -3094,13 +3151,13 @@
   saveBtn.disabled = false;
 }
 
-async function resumeV2(db, meta){
+async function resumeV2(db, meta, checkpoint){
   resumeBanner.style.display = 'none';
   autosaveSuspended = true;
   try{
-    const mainFile = await idbGet(db, 'media', 'main');
+    const mainFile = checkpoint ? checkpoint.mainFile : await idbGet(db, 'media', 'main');
     if(!mainFile){ setStatus('The saved clip could not be found.'); return; }
-    const edits = await idbAllEntries(db, 'edits');
+    const edits = checkpoint ? checkpoint.edits : await idbAllEntries(db, 'edits');
     if(meta.kind === 'image'){
       loadImageFile(mainFile);
       await waitFor(() => frames.length === 1, 15000);
@@ -3131,7 +3188,7 @@
     swapMaskFeather = meta.maskFeather != null ? meta.maskFeather : 16;
     batchFrom.value = meta.batchFrom || ''; batchTo.value = meta.batchTo || '';
     if(meta.swap){
-      const sf = await idbGet(db, 'media', 'swap');
+      const sf = checkpoint ? checkpoint.swapFile : await idbGet(db, 'media', 'swap');
       if(sf){
         loadSwapClip(sf);
         await waitFor(() => !swapExtractBtn.disabled, 20000);
@@ -3151,7 +3208,7 @@
     updateBatchPlan();
     if(meta.selectedIndex != null && frames[meta.selectedIndex]) selectFrame(meta.selectedIndex);
     savedMediaMain = mainFile; savedMediaSwap = (typeof swapFileObj !== 'undefined') ? swapFileObj : null; savedFramesRef = frames;
-    saveDirty.clear(); window.frameBenchMetaDirty = false; lastSavedAt = meta.savedAt; updateSaveHint();
+    saveDirty.clear(); window.frameBenchMetaDirty = !!checkpoint; if(checkpoint) savedFramesRef = null; lastSavedAt = meta.savedAt; updateSaveHint();
     setStatus(`Resumed — ${frames.length} frames, ${frames.filter(f => f.replaced).length} edited.`);
   } catch(err){
     setStatus('Could not resume: ' + err.message);
@@ -3289,7 +3346,6 @@
 let swapAnchor = null;    // first frame of a shift-click range
 let swapCancelled = false;
 let swapURL = null;
-let swapUndo = null;      // last batch, so it can be undone in one click
 let compareOn = false;
 let compareShownIndex = null;
 
@@ -3313,7 +3369,7 @@
   swapFileObj = file;
   swapFrames = [];
   swapStrip.innerHTML = '';
-  swapSelected = null; swapAnchor = null; swapUndo = null;
+  swapSelected = null; swapAnchor = null;
   swapUndoBtn.disabled = true;
   swapCountEl.textContent = '0';
   swapNameEl.textContent = file.name || '';
@@ -3521,8 +3577,7 @@
       await new Promise(r => setTimeout(r, 0));
     }
   }
-  swapUndo = undo;
-  swapUndoBtn.disabled = false;
+  rememberEdit(undo);
   updateReplacedCount();
   updateSelectedPanel();
   const first = pairs[0][0], last = pairs[pairs.length - 1][0];
@@ -3538,32 +3593,7 @@
   applySwapPairs(pairs);
 });
 
-swapUndoBtn.addEventListener('click', () => {
-  if(!swapUndo) return;
-  swapUndo.forEach(u => {
-    const f = frames[u.index];
-    if(!f) return;
-    const ctx = f.canvas.getContext('2d');
-    ctx.clearRect(0, 0, f.canvas.width, f.canvas.height);
-    ctx.drawImage(u.canvas, 0, 0);
-    f.replaced = u.replaced;
-    f.method = u.method;
-    f.clipSrc = u.clipSrc;
-    f.clipFit = u.clipFit;
-    const thumb = filmstrip.children[u.index];
-    if(thumb){
-      thumb.classList.toggle('replaced', !!f.replaced);
-      thumb.querySelector('.ribbon').textContent = ribbonLabel(f);
-      thumb.querySelector('img').src = f.replaced ? f.canvas.toDataURL('image/jpeg', 0.75) : f.originalDataURL;
-    }
-  });
-  const n = swapUndo.length;
-  swapUndo = null;
-  swapUndoBtn.disabled = true;
-  updateReplacedCount();
-  updateSelectedPanel();
-  setSwapStatus(`Undone — ${n} frame${n === 1 ? '' : 's'} put back the way they were.`);
-});
+swapUndoBtn.addEventListener('click', () => moveEdit(false));
 
 // --- side-by-side compare in the frame editor ---
 function compareCandidate(){
@@ -3862,7 +3892,6 @@
 
 let batchRunning = false;
 let batchCancelled = false;
-let batchUndo = null;
 
 function setBatchStatus(msg, busy){
   batchStatusEl.textContent = msg || '';
@@ -3949,7 +3978,7 @@
   batchRunning = true;
   batchCancelled = false;
   batchStopBtn.disabled = false;
-  batchUndoBtn.disabled = true;
+  updateEditButtons();
   setBatchProgress(0, total);
   updateBatchPlan();
 }
@@ -3957,7 +3986,8 @@
   batchRunning = false;
   batchStopBtn.disabled = true;
   [...filmstrip.children].forEach(c => c.classList.remove('batch-working'));
-  if(undo && undo.length){ batchUndo = undo; batchUndoBtn.disabled = false; }
+  rememberEdit(undo);
+  updateEditButtons();
   setBatchProgress(null);
   updateReplacedCount();
   updateSelectedPanel();
@@ -4006,7 +4036,7 @@
       const target = frames[i].canvas.toDataURL('image/png');
       const det = await window.faceSwapAPI.detect(target);
       const faces = (det && det.faces) || [];
-      if(!faces.length){ skipped++; }
+      if(!faces.length){ skipped++; markReview(i, 'skipped'); }
       else{
         let face = faces[0];
         if(faces.length > 1){
@@ -4028,9 +4058,11 @@
         const img = await loadImage(res.dataURL);
         undo.push(snapshotFrame(i));
         drawOnFrame(i, img, 'faceswap');
+        markReview(i, '');
         done++;
       }
     } catch(err){
+      markReview(i, 'failed');
       failed++;
       if(failed >= 3 && done === 0){
         finishBatch(undo, 'Face swap failed: ' + err.message);
@@ -4048,7 +4080,9 @@
 batchApplyResultBtn.addEventListener('click', async () => {
   const r = readBatchRange();
   if(!r || batchRunning || !resultImg.src) return;
+  const sourceFrames = frames;
   const img = await loadImage(resultImg.src);
+  if(frames !== sourceFrames || batchRunning) return;
   startBatch(r.count);
   const undo = [];
   for(let i = r.a; i <= r.b; i++){
@@ -4083,25 +4117,7 @@
 
 batchStopBtn.addEventListener('click', () => { batchCancelled = true; setBatchStatus('Stopping after this frame…', true); });
 
-batchUndoBtn.addEventListener('click', () => {
-  if(!batchUndo || batchRunning) return;
-  batchUndo.forEach(u => {
-    const f = frames[u.index];
-    if(!f) return;
-    const ctx = f.canvas.getContext('2d');
-    ctx.clearRect(0, 0, f.canvas.width, f.canvas.height);
-    ctx.drawImage(u.canvas, 0, 0);
-    f.replaced = u.replaced; f.method = u.method; f.clipSrc = u.clipSrc; f.clipFit = u.clipFit;
-    refreshThumb(u.index);
-  });
-  const n = batchUndo.length;
-  batchUndo = null;
-  batchUndoBtn.disabled = true;
-  updateReplacedCount();
-  updateSelectedPanel();
-  updateBatchPlan();
-  setBatchStatus(`Undone — ${n} frame${n === 1 ? '' : 's'} put back the way they were.`);
-});
+batchUndoBtn.addEventListener('click', () => moveEdit(false));
 
 // Keep the "Apply result to all" button in step with the Result box.
 new MutationObserver(() => { if(!batchRunning) updateBatchPlan(); })
@@ -4145,6 +4161,7 @@
 function dtUpdateButtons(){
   dtSendBtn.disabled = !window.drawThingsAPI || dtBusy || selectedIndex === null;
   dtStopBtn.disabled = !dtBusy;
+  if(window.frameBenchReviewReady) updateEditButtons();
 }
 
 async function dtCheck(){
@@ -4204,7 +4221,7 @@
   const i = selectedIndex;
   dtSetMsg(`Draw Things is working on frame ${i}… (watch progress in Draw Things)`, true);
   const t0 = performance.now();
-  const res = await dtRunOne(i, dtSeedValue(), 'single');
+  const res = await dtRunOne(i, dtSeedValue(), 'single').catch(err => ({ ok: false, error: err.message }));
   dtBusy = false; dtUpdateButtons();
   if(res.ok){
     showResultImage(res.dataURL);
@@ -4215,47 +4232,58 @@
 });
 dtStopBtn.addEventListener('click', () => { if(window.drawThingsAPI) window.drawThingsAPI.cancel(); batchCancelled = true; });
 
-batchDrawThingsBtn.addEventListener('click', async () => {
+batchDrawThingsBtn.addEventListener('click', () => runDrawThingsBatch(false));
+async function runDrawThingsBatch(retry){
   const r = readBatchRange();
-  if(!r || batchRunning) return;
+  const indices = retry ? [...dtFailed] : r ? Array.from({ length: r.count }, (_, i) => r.a + i) : [];
+  if(!indices.length || batchRunning || dtBusy) return;
   if(!dtPrompt.value.trim()){ setBatchStatus('Type a prompt in the Draw Things box (right side) first.'); dtPrompt.focus(); return; }
   if(!dtConnected && !(await dtCheck())){
     setBatchStatus('Draw Things isn\'t answering. Open Draw Things and turn on its API Server (HTTP), then try again.');
     return;
   }
   // A fixed seed keeps every frame in the batch looking the same.
-  let seed = dtSeedValue();
+  let seed = retry ? dtRetrySeed : dtSeedValue();
   if(seed < 0) seed = Math.floor(Math.random() * 2147483647);
-  startBatch(r.count);
+  dtRetrySeed = seed;
+  startBatch(indices.length);
   dtBusy = true; dtUpdateButtons();
   const undo = [];
   let done = 0, failed = 0, lastError = '';
   const t0 = performance.now();
-  for(let i = r.a; i <= r.b; i++){
+  for(const [position, i] of indices.entries()){
     if(batchCancelled) break;
     markWorking(i);
-    const left = r.b - i + 1;
+    const left = indices.length - position;
     const eta = done ? ` · about ${formatSeconds((performance.now() - t0) / 1000 / done * left)} left` : '';
-    setBatchStatus(`Draw Things: frame ${i} (${i - r.a + 1} of ${r.count})${eta}…`, true);
-    const res = await dtRunOne(i, seed, 'batch');
-    if(res.ok){
-      const img = await loadImage(res.dataURL);
-      undo.push(snapshotFrame(i));
-      drawOnFrame(i, img, 'drawthings');
-      done++;
-    } else if(res.cancelled){
-      break;
-    } else {
-      failed++; lastError = res.error;
+    setBatchStatus(`Draw Things: frame ${i} (${position + 1} of ${indices.length})${eta}…`, true);
+    try {
+      const res = await dtRunOne(i, seed, 'batch');
+      if(res.ok){
+        const img = await loadImage(res.dataURL);
+        undo.push(snapshotFrame(i));
+        drawOnFrame(i, img, 'drawthings');
+        dtFailed.delete(i);
+        markReview(i, '');
+        done++;
+      } else if(res.cancelled){
+        break;
+      } else {
+        throw new Error(res.error);
+      }
+    } catch(err){
+      dtFailed.add(i);
+      markReview(i, 'failed');
+      failed++; lastError = err.message;
       if(done === 0 && failed >= 2) break;
     }
-    setBatchProgress(i - r.a + 1, r.count);
+    setBatchProgress(position + 1, indices.length);
   }
   dtBusy = false; dtUpdateButtons();
   finishBatch(undo, (batchCancelled ? 'Stopped. ' : (failed && !done ? '' : 'Done. ')) +
     `Draw Things changed ${done} frame${done === 1 ? '' : 's'} (seed ${seed}).` +
     (failed ? ` ${failed} failed: ${lastError}` : '') + (done ? ' Click Undo to put them back.' : ''));
-});
+}
 
 // keep the Send button in step with frame selection
 document.getElementById('filmstrip').addEventListener('click', () => setTimeout(dtUpdateButtons, 0));
@@ -4293,32 +4321,55 @@
 }
 
 exportExactBtn.addEventListener('click', async () => {
-  if(!frames.length || !window.exportAPI || exportJob) return;
+  if(!frames.length || !window.exportAPI || exportJob || batchRunning || !stopExtractBtn.disabled){
+    setStatus('Finish extracting or editing frames before exporting.');
+    return;
+  }
   exportExactBtn.disabled = true;
   exportStopped = false;
   exportRevealBtn.style.display = 'none';
   const format = exportFormat.value;
   const baseName = ((currentVideoFile && currentVideoFile.name) || 'clip').replace(/\.[^.]+$/, '') + ' - Frame Bench';
-  const fps = Math.max(1, Math.min(120, Number(fpsInput.value) || 30));
+  const player = document.createElement('video');
+  player.muted = true;
   try{
+    if(!(await chooseExport())) return;
+    const { fps, from, count, sourceFrames } = exportPlan();
+    const extracted = new Map(frames.map(f => [Math.round((f.time - from) * fps), f.canvas]));
+    const sourceCanvas = document.createElement('canvas');
+    sourceCanvas.width = frames[0].canvas.width;
+    sourceCanvas.height = frames[0].canvas.height;
+    const ctx = sourceCanvas.getContext('2d');
+
     const begin = await window.exportAPI.begin({ suggestedName: baseName, format });
     if(begin.cancelled) return;
     if(!begin.ok) throw new Error(begin.error);
     exportJob = begin.jobId;
+    resetBtn.disabled = true;
+    extractBtn.disabled = true;
+    video.pause();
     setWorkflowStep(3);
     showExportProgress('Step 1 of 2 — preparing frames…', 0);
     // Step 1: hand every frame to the export tool as a lossless PNG.
-    for(let i = 0; i < frames.length; i++){
+    for(let i = 0; i < count; i++){
       if(exportStopped) throw new Error('stopped');
-      if(i % 4 === 0) showExportProgress(`Step 1 of 2 — preparing frame ${i + 1} of ${frames.length}…`, 0.5 * i / frames.length);
-      const blob = await new Promise(res => frames[i].canvas.toBlob(res, 'image/png'));
+      if(i % 4 === 0) showExportProgress(`Step 1 of 2 — preparing frame ${i + 1} of ${count}…`, 0.5 * i / count);
+      let canvas = extracted.get(i);
+      if(!canvas && sourceFrames){
+        await readSourceAt(player, from + i / fps);
+        ctx.drawImage(player, 0, 0, sourceCanvas.width, sourceCanvas.height);
+        canvas = sourceCanvas;
+      }
+      if(!canvas) throw new Error('A frame is missing. Extract the range again before exporting.');
+      const blob = await new Promise(res => canvas.toBlob(res, 'image/png'));
       if(!blob) throw new Error('Could not prepare frame ' + (i + 1) + '.');
       await window.exportAPI.frame(exportJob, i, await blob.arrayBuffer());
     }
     // The original clip's sound, trimmed to the same stretch of time.
     let audioPath = '';
     const isVideoSource = currentVideoFile && currentVideoFile.type && currentVideoFile.type.startsWith('video/');
-    if(isVideoSource || (currentVideoFile && !currentVideoFile.type)){
+    const includeTimecode = format === 'mov' && exportTimecode.checked;
+    if((exportAudio.checked || includeTimecode) && (isVideoSource || (currentVideoFile && !currentVideoFile.type))){
       audioPath = window.exportAPI.pathForFile(currentVideoFile);
       if(!audioPath && currentVideoFile.size){
         showExportProgress('Copying the clip\'s sound…', 0.5);
@@ -4328,10 +4379,10 @@
     }
     if(exportStopped) throw new Error('stopped');
     showExportProgress('Step 2 of 2 — building the video…', 0.5);
-    const result = await window.exportAPI.finish({ jobId: exportJob, fps, format, audioPath, audioStart: frames[0].time || 0 });
+    const result = await window.exportAPI.finish({ jobId: exportJob, fps, format, audioPath, audioStart: from, keepAudio: exportAudio.checked, includeTimecode });
     if(!result.ok) throw new Error(result.error);
     const name = result.outPath.split('/').pop();
-    showExportProgress(`Saved "${name}" — ${frames.length} frames at ${fps} fps${audioPath ? ', with the original sound' : ''}.`, 1, true);
+    showExportProgress(`Saved "${name}" — ${count} frames at ${fps} fps${result.timecode ? ` · timecode ${result.timecode}` : ''}.`, 1, true);
     exportRevealBtn.style.display = '';
     exportRevealBtn.onclick = () => window.exportAPI.reveal(result.outPath);
     setStatus(`Exported ${name}.`);
@@ -4344,6 +4395,9 @@
       catch(cleanupError){ console.error('Could not clean up the export', cleanupError); }
     }
   } finally {
+    if(exportJob){ resetBtn.disabled = false; extractBtn.disabled = !Number.isFinite(video.duration); }
+    player.removeAttribute('src');
+    player.load();
     exportJob = null;
     exportExactBtn.disabled = !frames.length || currentVideoFile?.type?.startsWith('image/');
   }
@@ -4401,8 +4455,272 @@
     if(box){ box.checked = !box.checked; box.dispatchEvent(new Event('change')); }
   }
   else if(k === 'Escape'){ if(compareOn) toggleCompare(false); }
+});
+
+const editUndo = [], editRedo = [];
+let historyFrames = frames;
+const dtFailed = new Set();
+let dtRetrySeed = -1;
+const byId = id => document.getElementById(id);
+const redoEditBtn = byId('redoEditBtn');
+const dtRetryBtn = byId('dtRetryBtn');
+const playRangeBtn = byId('playRangeBtn');
+const nextEditedBtn = byId('nextEditedBtn');
+const nextFailedBtn = byId('nextFailedBtn');
+const focusPreviewBtn = byId('focusPreviewBtn');
+
+function updateEditButtons(){
+  if(historyFrames !== frames){
+    historyFrames = frames;
+    editUndo.length = editRedo.length = 0;
+    dtFailed.clear();
+  }
+  batchUndoBtn.disabled = swapUndoBtn.disabled = batchRunning || !editUndo.length;
+  redoEditBtn.disabled = batchRunning || !editRedo.length;
+  dtRetryBtn.disabled = dtBusy || batchRunning || !dtFailed.size;
+  playRangeBtn.disabled = !frames.length;
+  nextEditedBtn.disabled = !frames.some(f => f.replaced);
+  nextFailedBtn.disabled = !frames.some(f => f.review === 'failed');
+  focusPreviewBtn.disabled = selectedIndex === null;
+}
+function rememberEdit(snapshots){
+  updateEditButtons();
+  if(!snapshots?.length) return;
+  editUndo.push(snapshots);
+  if(editUndo.length > 8) editUndo.shift();
+  editRedo.length = 0;
+  updateEditButtons();
+}
+function moveEdit(redo){
+  updateEditButtons();
+  if(batchRunning || dtBusy) return;
+  const from = redo ? editRedo : editUndo;
+  const to = redo ? editUndo : editRedo;
+  const action = from.pop();
+  if(!action) return;
+  to.push(action.map(u => snapshotFrame(u.index)));
+  for(const u of action){
+    const f = frames[u.index];
+    const ctx = f.canvas.getContext('2d');
+    ctx.clearRect(0, 0, f.canvas.width, f.canvas.height);
+    ctx.drawImage(u.canvas, 0, 0);
+    Object.assign(f, { replaced: u.replaced, method: u.method, clipSrc: u.clipSrc, clipFit: u.clipFit });
+    refreshThumb(u.index);
+    saveDirty.add(u.index);
+  }
+  updateReplacedCount();
+  updateSelectedPanel();
+  setBatchStatus((redo ? 'Redid' : 'Undid') + ' edit on ' + action.length + ' frame(s).');
+}
+redoEditBtn.onclick = () => moveEdit(true);
+dtRetryBtn.onclick = () => runDrawThingsBatch(true);
+function markReview(i, review){
+  if(!frames[i]) return;
+  frames[i].review = review;
+  const thumb = filmstrip.children[i];
+  if(review) thumb.dataset.review = review;
+  else delete thumb.dataset.review;
+}
+function jumpReview(matches){
+  for(let offset = 1; offset <= frames.length; offset++){
+    const i = ((selectedIndex ?? -1) + offset) % frames.length;
+    if(matches(frames[i])) { selectAndShow(i); return; }
+  }
+}
+nextEditedBtn.onclick = () => jumpReview(f => f.replaced);
+nextFailedBtn.onclick = () => jumpReview(f => f.review === 'failed');
+
+const recipePicker = byId('dtRecipePicker');
+const recipeKey = 'frameBench.drawThingsRecipes';
+let recipes;
+try { recipes = JSON.parse(localStorage.getItem(recipeKey) || '[]'); } catch { recipes = []; }
+if(!Array.isArray(recipes)) recipes = [];
+const recipeInputs = [dtPrompt, dtNegative, dtStrength, dtSeed, dtSize];
+function renderRecipes(){
+  recipePicker.length = 1;
+  recipes.forEach(({ name }, i) => recipePicker.add(new Option(name, i)));
+}
+renderRecipes();
+byId('dtRecipeSave').onclick = () => {
+  const name = dtPrompt.value.trim().slice(0, 48);
+  if(!name){ dtSetMsg('Enter a prompt to save a recipe.'); dtPrompt.focus(); return; }
+  const entry = { name, values: recipeInputs.map(input => input.value) };
+  const index = recipes.findIndex(r => r.name === name);
+  if(index === -1) recipes.push(entry);
+  else recipes[index] = entry;
+  try {
+    localStorage.setItem(recipeKey, JSON.stringify(recipes));
+    renderRecipes();
+    recipePicker.value = index === -1 ? recipes.length - 1 : index;
+    dtSetMsg('Recipe saved.');
+  } catch(err){ dtSetMsg('Could not save recipe: ' + err.message); }
+};
+recipePicker.onchange = () => {
+  const recipe = recipes[recipePicker.value];
+  if(!recipe) return;
+  recipeInputs.forEach((input, i) => { input.value = recipe.values[i]; });
+  dtShowStrength();
+  dtSaveSettings();
+};
+
+const previewDialog = byId('previewDialog');
+const reviewCanvas = byId('reviewCanvas');
+const previewSplit = byId('previewSplit');
+const previewZoom = byId('previewZoom');
+const previewWipe = byId('previewWipe');
+let reviewAnimation, previewOriginal, previewFrame, previewToken = 0;
+function drawReview(frame, index){
+  reviewCanvas.width = frame.canvas.width;
+  reviewCanvas.height = frame.canvas.height;
+  const ctx = reviewCanvas.getContext('2d');
+  ctx.drawImage(frame.canvas, 0, 0);
+  if(previewOriginal && !previewSplit.hidden){
+    const width = reviewCanvas.width * Number(previewSplit.value) / 100;
+    ctx.save();
+    ctx.beginPath();
+    ctx.rect(0, 0, width, reviewCanvas.height);
+    ctx.clip();
+    ctx.drawImage(previewOriginal, 0, 0, reviewCanvas.width, reviewCanvas.height);
+    ctx.restore();
+  }
+  byId('previewReadout').textContent = 'Frame ' + index;
+}
+function openReview(play){
+  if(!frames.length || previewDialog.open || (!play && selectedIndex === null)) return;
+  previewOriginal = null;
+  previewSplit.hidden = true;
+  reviewCanvas.classList.remove('actual-size');
+  previewZoom.textContent = '100% zoom';
+  previewWipe.hidden = play;
+  previewFrame = selectedIndex ?? 0;
+  previewDialog.showModal();
+  if(!play){ drawReview(frames[previewFrame], previewFrame); return; }
+  const range = readBatchRange() || { a: 0, b: frames.length - 1, count: frames.length };
+  const fps = Number(fpsInput.value) || 30;
+  const started = performance.now();
+  let last = -1;
+  function playFrame(now){
+    const i = range.a + Math.floor((now - started) * fps / 1000) % range.count;
+    if(i !== last){ drawReview(frames[i], i); last = i; }
+    reviewAnimation = requestAnimationFrame(playFrame);
+  }
+  reviewAnimation = requestAnimationFrame(playFrame);
+}
+previewDialog.onclose = () => { cancelAnimationFrame(reviewAnimation); previewToken++; };
+previewZoom.onclick = () => {
+  previewZoom.textContent = reviewCanvas.classList.toggle('actual-size') ? 'Fit' : '100% zoom';
+};
+previewWipe.onclick = async () => {
+  const token = ++previewToken;
+  previewSplit.hidden = !previewSplit.hidden;
+  const frame = frames[previewFrame];
+  if(!previewSplit.hidden){
+    try {
+      const original = await loadImage(frame.originalDataURL);
+      if(token !== previewToken) return;
+      previewOriginal = original;
+    } catch { previewSplit.hidden = true; }
+  }
+  drawReview(frame, previewFrame);
+};
+previewSplit.oninput = () => drawReview(frames[previewFrame], previewFrame);
+playRangeBtn.onclick = () => openReview(true);
+focusPreviewBtn.onclick = () => openReview(false);
+document.addEventListener('keydown', e => {
+  if(e.key.toLowerCase() === 'p' && !e.metaKey && !e.ctrlKey && !e.altKey &&
+     !e.target.closest('input,textarea,select,[contenteditable],dialog') && !document.querySelector('dialog[open],.mask-backdrop.open,.kb-backdrop.open')){
+    e.preventDefault();
+    openReview(false);
+  }
 });
 
+const savedVersions = byId('savedVersions');
+byId('saveHistoryBtn').onclick = async () => {
+  const list = byId('savedVersionList');
+  try {
+    const db = await openDB2();
+    const versions = (await idbAllEntries(db, 'history')).reverse();
+    list.replaceChildren();
+    for(const [, version] of versions){
+      const button = document.createElement('button');
+      button.textContent = version.meta.videoName + ' · ' + new Date(version.meta.savedAt).toLocaleString();
+      button.onclick = () => {
+        if(isBusyForSave() || saveInFlight){ setStatus('Wait for the current operation to finish before restoring.'); savedVersions.close(); return; }
+        if(needsSave() && !window.confirm('Restore this version and replace the current unsaved edits?')) return;
+        savedVersions.close();
+        resumeV2(db, version.meta, version);
+      };
+      list.append(button);
+    }
+    if(!versions.length) list.textContent = 'No saved versions yet.';
+  } catch(err){ list.textContent = 'Could not load versions: ' + err.message; }
+  savedVersions.showModal();
+};
+window.frameBenchReviewReady = true;
+updateEditButtons();
+
+const exportOptions = byId('exportOptions');
+const exportScope = byId('exportScope'), exportHandles = byId('exportHandles');
+const exportAudio = byId('exportAudio'), exportTimecode = byId('exportTimecode');
+function exportPlan(){
+  const interval = frames.length > 1 ? (frames.at(-1).time - frames[0].time) / (frames.length - 1) : 0;
+  const requestedFps = Number(fpsInput.value) || 30;
+  const measuredFps = interval > 0 ? 1 / interval : requestedFps;
+  const fps = Math.abs(measuredFps - requestedFps) < 0.001 ? requestedFps : Math.round(measuredFps * 1000) / 1000;
+  const first = frames.findIndex(f => f.replaced);
+  const last = frames.findLastIndex(f => f.replaced);
+  const scope = exportScope.value;
+  const edited = scope === 'edited' && first >= 0;
+  const start = Number(frames[edited ? first : 0]?.time) || 0;
+  const end = (Number(frames[edited ? last : frames.length - 1]?.time) || 0) + 1 / fps;
+  const duration = Number.isFinite(video.duration) && video.duration > 0 ? video.duration : end;
+  const handles = edited ? clampInt(Number(exportHandles.value) || 0, 0, 120) : 0;
+  const from = scope === 'whole' ? 0 : Math.max(0, start - handles / fps);
+  const to = scope === 'whole' ? duration : Math.min(duration, end + handles / fps);
+  const count = Math.max(1, scope === 'whole' ? Math.ceil((to - from) * fps - 1e-6) : Math.round((to - from) * fps));
+  return { fps, from, count, sourceFrames: scope === 'whole' || handles > 0 };
+}
+function refreshExportSummary(){
+  exportHandles.disabled = exportScope.value !== 'edited';
+  exportTimecode.disabled = exportFormat.value !== 'mov';
+  const { count, fps } = exportPlan();
+  byId('exportSummary').textContent = count + ' frames · ' + (count / fps).toFixed(2) + 's · ' +
+    (exportFormat.value === 'mp4' ? 'H.264 MP4' : 'ProRes 422 HQ MOV') + ' · ' +
+    (exportAudio.checked ? 'Original audio if present' : 'Silent');
+}
+exportOptions.addEventListener('input', refreshExportSummary);
+function chooseExport(){
+  exportScope.options[0].disabled = !frames.some(f => f.replaced);
+  if(exportScope.options[0].disabled && exportScope.value === 'edited') exportScope.value = 'extracted';
+  refreshExportSummary();
+  return new Promise(resolve => {
+    exportOptions.returnValue = 'cancel';
+    exportOptions.addEventListener('close', () => resolve(exportOptions.returnValue === 'save'), { once: true });
+    exportOptions.showModal();
+  });
+}
+function readSourceAt(player, time){
+  if(player.readyState >= 2 && Math.abs(player.currentTime - time) < .0001) return Promise.resolve();
+  return new Promise((resolve, reject) => {
+    const controller = new AbortController();
+    function finish(error){
+      clearTimeout(timeout);
+      controller.abort();
+      if(error) reject(error);
+      else resolve();
+    }
+    const timeout = setTimeout(() => finish(new Error('Timed out reading the source clip.')), 15000);
+    player.addEventListener('seeked', () => finish(), { signal: controller.signal });
+    player.addEventListener('error', () => finish(new Error('Could not decode the source clip.')), { signal: controller.signal });
+    if(!player.src) player.src = video.currentSrc || video.src;
+    if(player.readyState) player.currentTime = time;
+    else player.addEventListener('loadeddata', () => {
+      if(Math.abs(player.currentTime - time) < .0001) finish();
+      else player.currentTime = time;
+    }, { once: true, signal: controller.signal });
+  });
+}
+
 checkForSavedSession();
 </script>
 
--- main.js
+++ main.js
@@ -2,7 +2,7 @@
 const path = require('path');
 const fs = require('fs');
 const os = require('os');
-const { spawn } = require('child_process');
+const { spawn, spawnSync } = require('child_process');
 
 function createWindow(){
   const { x, y, width, height } = screen.getDisplayNearestPoint(screen.getCursorScreenPoint()).workArea;
@@ -259,7 +259,6 @@
     negative_prompt: negativePrompt || '',
     init_images: [base64],
     strength: Number(strength),
-    denoising_strength: Number(strength),
     seed: Number.isFinite(Number(seed)) ? Number(seed) : -1,
     width: Number(width),
     height: Number(height),
@@ -351,7 +350,38 @@
   return p;
 }
 
-function exportFinish(event, { jobId, fps, format, audioPath, audioStart }) {
+function sourceTimecode(ffmpeg, sourcePath, offset, fps) {
+  const probe = spawnSync(ffmpeg, ['-hide_banner', '-i', sourcePath], { encoding: 'utf8', timeout: 4000, maxBuffer: 1024 * 1024 });
+  const output = probe.stderr || '';
+  const rateMatch = output.match(/\b(\d+(?:\.\d+)?) fps\b/);
+  const match = output.match(/\btimecode\s*:\s*(\d\d):(\d\d):(\d\d)([:;])(\d\d)/i);
+  if (!match || !rateMatch) return null;
+  const sourceFps = Number(rateMatch[1]);
+  const nominal = Math.round(sourceFps);
+  if (Math.round(fps) !== nominal || Math.abs(fps - sourceFps) > 0.1) return null;
+  const [, hours, minutes, seconds, separator, frame] = match;
+  const totalMinutes = Number(hours) * 60 + Number(minutes);
+  let tcFrames = ((totalMinutes * 60 + Number(seconds)) * nominal) + Number(frame);
+  if (separator === ';') {
+    if (![30, 60].includes(nominal) || Math.abs(fps - nominal * 1000 / 1001) > 0.005) return null;
+    const drop = nominal === 60 ? 4 : 2;
+    const perTen = nominal * 600 - drop * 9;
+    const perMinute = nominal * 60 - drop;
+    tcFrames -= drop * (totalMinutes - Math.floor(totalMinutes / 10));
+    const actual = (tcFrames + Math.round(offset * fps)) % (perTen * 144);
+    const remainder = actual % perTen;
+    tcFrames = actual + drop * (9 * Math.floor(actual / perTen) +
+      Math.max(0, Math.floor((remainder - drop) / perMinute)));
+  } else {
+    tcFrames += Math.round(offset * fps);
+  }
+  const wholeSeconds = Math.floor(tcFrames / nominal);
+  const pad = n => String(n).padStart(2, '0');
+  return [Math.floor(wholeSeconds / 3600) % 24, Math.floor(wholeSeconds / 60) % 60, wholeSeconds % 60].map(pad).join(':') +
+    separator + pad(tcFrames % nominal);
+}
+
+function exportFinish(event, { jobId, fps, format, audioPath, audioStart, keepAudio = true, includeTimecode }) {
   const job = exportJobs.get(jobId);
   if (!job) return Promise.resolve({ ok: false, error: 'Export was cancelled.' });
   const ffmpeg = findFfmpeg();
@@ -359,7 +389,11 @@
   const rate = String(Number(fps) || 30);
   const duration = job.count / (Number(fps) || 30);
   const args = ['-y', '-hide_banner', '-framerate', rate, '-i', path.join(job.dir, 'f%06d.png')];
-  const hasAudio = audioPath && fs.existsSync(audioPath);
+  if (!ffmpeg) return Promise.resolve({ ok: false, error: 'The video tool (FFmpeg) is unavailable.' });
+  const sourceExists = audioPath && fs.existsSync(audioPath);
+  const offset = Math.max(0, Number(audioStart) || 0);
+  const hasAudio = keepAudio && sourceExists;
+  const timecode = isMov && includeTimecode && sourceExists ? sourceTimecode(ffmpeg, audioPath, offset, Number(rate)) : null;
   if (hasAudio) args.push('-ss', String(Math.max(0, Number(audioStart) || 0)), '-t', duration.toFixed(3), '-i', audioPath);
   args.push('-map', '0:v:0');
   if (hasAudio) args.push('-map', '1:a:0?');
@@ -373,6 +407,7 @@
       '-c:v', 'libx264', '-preset', 'medium', '-crf', '16', ...colour, '-movflags', '+faststart');
     if (hasAudio) args.push('-c:a', 'aac', '-b:a', '256k');
   }
+  if (timecode) args.push('-timecode', timecode);
   args.push('-r', rate, '-frames:v', String(job.count), job.outPath);
 
   return new Promise((resolve) => {
@@ -391,7 +426,7 @@
       const outPath = job.outPath;
       fs.rmSync(job.dir, { recursive: true, force: true });
       exportJobs.delete(jobId);
-      if (code === 0) resolve({ ok: true, outPath });
+      if (code === 0) resolve({ ok: true, outPath, timecode });
       else resolve({ ok: false, error: job.cancelled ? 'Export stopped.' : 'FFmpeg could not finish: ' + log.split('\n').filter(Boolean).slice(-3).join(' ') });
     });
   });
FRAMEBENCH_WORKFLOW_PATCH
if /usr/bin/patch -d "$DEST" -p0 -f --dry-run < "$WORKFLOW_PATCH" >/dev/null 2>&1; then
  /usr/bin/patch -d "$DEST" -p0 -f < "$WORKFLOW_PATCH"
elif ! /usr/bin/patch -d "$DEST" -p0 -f -R --dry-run < "$WORKFLOW_PATCH" >/dev/null 2>&1; then
  alert "The Draw Things and workflow update could not be applied. Your installed app was kept."
  exit 1
fi
SHOT_PATCH="$WORK/framebench-shot-tools.patch"
/bin/cat > "$SHOT_PATCH" <<'FRAMEBENCH_SHOT_PATCH'
--- index.html
+++ index.html
@@ -876,6 +876,11 @@
   #previewViewport{height:75vh;overflow:auto;display:flex;background:var(--bg);margin-top:8px;}
   #reviewCanvas{display:block;flex:none;margin:auto;object-fit:contain;max-width:100%;max-height:100%;}
   #reviewCanvas.actual-size{max-width:none;max-height:none;}
+  .shot-grid{display:grid;gap:10px;margin-top:12px;max-width:620px;}
+  .shot-grid>div{display:flex;gap:6px;flex-wrap:wrap;align-items:center;}
+  #shotStatus{font-size:12px;color:var(--dim);}
+  .frame-thumb.shot-flag{outline:2px solid var(--amber);outline-offset:-2px;}
+  .frame-thumb.shot-flag::before{content:'!';position:absolute;top:1px;right:2px;padding:0 4px;color:var(--bg);background:var(--amber);z-index:4;}
 </style>
 </head>
 <body>
@@ -1121,6 +1126,8 @@
         <div class="review-actions">
           <button id="nextEditedBtn" disabled>Next edited</button>
           <button id="nextFailedBtn" disabled>Next failed</button>
+          <button id="shotToolsBtn" disabled>Shot tools…</button>
+          <button id="shotNext" title="Jump to the next tracking or flicker warning" disabled>Next flagged</button>
           <button id="focusPreviewBtn" title="Focus preview (P)" disabled>Focus preview</button>
         </div>
       </div>
@@ -1200,10 +1207,22 @@
 
   </div>
 
+  <dialog id="shotTools" class="feature-dialog" aria-labelledby="shotTitle">
+    <form method="dialog"><strong id="shotTitle">Shot tools</strong><button>Close</button></form>
+    <div class="shot-grid">
+      <div><button id="shotPaint">Paint / correct mask</button><button data-shot-action="track">Track both ways</button></div>
+      <div><button id="shotApprove">Approve this frame</button><button data-shot-action="look">Apply approved look</button><button data-shot-action="generate">Generate with approved look</button></div>
+      <div><button data-shot-action="scan">Scan for flicker</button><button data-shot-action="retry">Retry flagged with Draw Things</button><button data-shot-action="color">Match colour to this frame</button><button data-shot-action="remove">Remove masked object</button></div>
+      <div><button data-shot-action="restore">Denoise / deblock</button><label>Strength <input id="shotRestoreStrength" type="range" min="10" max="100" value="45"></label></div>
+      <label><input id="shotUseMask" type="checkbox"> Limit edits to tracked mask</label>
+      <div><button type="button" id="shotStop" disabled>Stop</button><output id="shotStatus" aria-live="polite"></output></div>
+    </div>
+  </dialog>
   <dialog id="previewDialog" class="feature-dialog preview-dialog" aria-label="Frame preview">
     <form method="dialog" class="review-actions">
       <button type="button" id="previewZoom">100% zoom</button>
       <button type="button" id="previewWipe">Before / after</button>
+      <button type="button" id="reviewOriginal" hidden>Show original</button>
       <input id="previewSplit" type="range" min="0" max="100" value="50" aria-label="Before and after split" hidden>
       <output id="previewReadout"></output>
       <button>Close</button>
@@ -1218,6 +1237,7 @@
     <form method="dialog">
       <label>Export <select id="exportScope"><option value="edited">Edited range</option><option value="extracted" selected>Extracted range</option><option value="whole">Whole source clip</option></select></label>
       <label>Handles per side <input id="exportHandles" type="number" min="0" max="120" value="0"></label>
+      <label><input id="exportUpscale" type="checkbox"> Upscale 2× (Lanczos)</label>
       <label><input id="exportAudio" type="checkbox" checked> Keep original audio if present</label>
       <label><input id="exportTimecode" type="checkbox" checked> Include source timecode if available (MOV)</label>
       <output id="exportSummary"></output>
@@ -2166,7 +2186,7 @@
 }
 
 function openFile(file){
-  if(!file || (typeof exportJob !== 'undefined' && exportJob) || (typeof batchRunning !== 'undefined' && batchRunning)) return;
+  if(!file || (window.frameBenchShotReady && shotBusy) || (typeof exportJob !== 'undefined' && exportJob) || (typeof batchRunning !== 'undefined' && batchRunning)) return;
   if(file.type && file.type.startsWith('image/')){
     loadImageFile(file);
     return;
@@ -3032,7 +3052,7 @@
     (typeof swapFileObj !== 'undefined' && swapFileObj && savedMediaSwap !== swapFileObj);
 }
 function isBusyForSave(){
-  return !stopExtractBtn.disabled || (typeof batchRunning !== 'undefined' && batchRunning) ||
+  return (window.frameBenchShotReady && shotBusy) || !stopExtractBtn.disabled || (typeof batchRunning !== 'undefined' && batchRunning) ||
     (typeof exportJob !== 'undefined' && exportJob) || (typeof swapStopBtn !== 'undefined' && !swapStopBtn.disabled) ||
     (typeof dtBusy !== 'undefined' && dtBusy);
 }
@@ -3821,6 +3841,19 @@
 document.getElementById('maskFillBtn').addEventListener('click', () => { const x = swapMask.getContext('2d'); x.fillStyle = '#fff'; x.fillRect(0, 0, swapMask.width, swapMask.height); renderMask(); });
 function closeMaskPainter(){
   maskBackdrop.classList.remove('open');
+  if(shotPainting){
+    const { i, old, oldFeather } = shotPainting;
+    if(maskHasPaint()) shotKeys.set(i, swapMask);
+    else shotKeys.delete(i);
+    shotTracks.clear();
+    frames.forEach(f => { f.trackIssue = false; });
+    renderShotFlags();
+    swapMask = old;
+    swapMaskFeather = oldFeather;
+    shotPainting = null;
+    openShotTools();
+    return;
+  }
   if(maskHasPaint()) swapMaskOn.checked = true;
   window.frameBenchMetaDirty = true;
   updateMaskNote();
@@ -4187,11 +4220,11 @@
   const r64 = v => Math.max(64, Math.round(v * scale / 64) * 64);
   return { width: r64(w), height: r64(h) };
 }
-function dtFrameDataURL(i, size){
+function dtFrameDataURL(i, size, input){
   const f = frames[i];
   const c = document.createElement('canvas');
   c.width = size.width; c.height = size.height;
-  c.getContext('2d').drawImage(f.canvas, 0, 0, c.width, c.height);
+  c.getContext('2d').drawImage(input || f.canvas, 0, 0, c.width, c.height);
   return c.toDataURL('image/png');
 }
 function dtSeedValue(){
@@ -4199,11 +4232,11 @@
   return Number.isFinite(v) ? v : -1;
 }
 
-async function dtRunOne(i, seed, jobId){
+async function dtRunOne(i, seed, jobId, input){
   const f = frames[i];
   const size = dtWorkSize(f.canvas.width, f.canvas.height);
   const res = await window.drawThingsAPI.img2img({
-    jobId, imageDataURL: dtFrameDataURL(i, size),
+    jobId, imageDataURL: dtFrameDataURL(i, size, input),
     prompt: dtPrompt.value.trim(), negativePrompt: dtNegative.value.trim(),
     strength: Number(dtStrength.value), seed, width: size.width, height: size.height
   });
@@ -4379,7 +4412,7 @@
     }
     if(exportStopped) throw new Error('stopped');
     showExportProgress('Step 2 of 2 — building the video…', 0.5);
-    const result = await window.exportAPI.finish({ jobId: exportJob, fps, format, audioPath, audioStart: from, keepAudio: exportAudio.checked, includeTimecode });
+    const result = await window.exportAPI.finish({ jobId: exportJob, fps, format, audioPath, audioStart: from, keepAudio: exportAudio.checked, includeTimecode, upscale: byId('exportUpscale').checked });
     if(!result.ok) throw new Error(result.error);
     const name = result.outPath.split('/').pop();
     showExportProgress(`Saved "${name}" — ${count} frames at ${fps} fps${result.timecode ? ` · timecode ${result.timecode}` : ''}.`, 1, true);
@@ -4482,6 +4515,11 @@
   nextEditedBtn.disabled = !frames.some(f => f.replaced);
   nextFailedBtn.disabled = !frames.some(f => f.review === 'failed');
   focusPreviewBtn.disabled = selectedIndex === null;
+  if(window.frameBenchShotReady){
+    resetShotTools();
+    byId('shotToolsBtn').disabled = selectedIndex === null;
+    byId('shotNext').disabled = !frames.some(f=>f.trackIssue||f.flickerIssue);
+  }
 }
 function rememberEdit(snapshots){
   updateEditButtons();
@@ -4592,6 +4630,16 @@
   reviewCanvas.classList.remove('actual-size');
   previewZoom.textContent = '100% zoom';
   previewWipe.hidden = play;
+  const originalToggle = byId('reviewOriginal');
+  originalToggle.hidden = !play;
+  originalToggle.textContent = 'Show original';
+  let originalView = false;
+  const originalCache = new Map();
+  originalToggle.onclick = () => {
+    originalView = !originalView;
+    originalToggle.textContent = originalView ? 'Show edited' : 'Show original';
+    last = -1;
+  };
   previewFrame = selectedIndex ?? 0;
   previewDialog.showModal();
   if(!play){ drawReview(frames[previewFrame], previewFrame); return; }
@@ -4601,7 +4649,27 @@
   let last = -1;
   function playFrame(now){
     const i = range.a + Math.floor((now - started) * fps / 1000) % range.count;
-    if(i !== last){ drawReview(frames[i], i); last = i; }
+    if(i !== last){
+      const frame = frames[i];
+      if(originalView && frame.replaced){
+        for(let ahead=0;ahead<5;ahead++){
+          const j=range.a+(i-range.a+ahead)%range.count;
+          if(!frames[j].replaced||originalCache.has(j)) continue;
+          const image=new Image();
+          image.src=frames[j].originalDataURL;
+          if(originalCache.size>=24) originalCache.delete(originalCache.keys().next().value);
+          originalCache.set(j,image);
+        }
+        const original=originalCache.get(i);
+        if(original?.complete && original.naturalWidth){
+          reviewCanvas.width=frame.canvas.width;
+          reviewCanvas.height=frame.canvas.height;
+          reviewCanvas.getContext('2d').drawImage(original,0,0,reviewCanvas.width,reviewCanvas.height);
+          byId('previewReadout').textContent='Original frame '+i;
+          last=i;
+        }
+      } else { drawReview(frame, i); last = i; }
+    }
     reviewAnimation = requestAnimationFrame(playFrame);
   }
   reviewAnimation = requestAnimationFrame(playFrame);
@@ -4686,7 +4754,7 @@
   const { count, fps } = exportPlan();
   byId('exportSummary').textContent = count + ' frames · ' + (count / fps).toFixed(2) + 's · ' +
     (exportFormat.value === 'mp4' ? 'H.264 MP4' : 'ProRes 422 HQ MOV') + ' · ' +
-    (exportAudio.checked ? 'Original audio if present' : 'Silent');
+    (exportAudio.checked ? 'Original audio if present' : 'Silent') + (byId('exportUpscale').checked ? ' · 2× upscale' : '');
 }
 exportOptions.addEventListener('input', refreshExportSummary);
 function chooseExport(){
@@ -4718,9 +4786,435 @@
       if(Math.abs(player.currentTime - time) < .0001) finish();
       else player.currentTime = time;
     }, { once: true, signal: controller.signal });
+  });
+}
+
+/* Local shot tools. Pixel analysis is downsampled; compositing uses the full frame. */
+const shotDialog = byId('shotTools');
+const shotStatus = byId('shotStatus');
+const shotMaskMode = byId('shotUseMask');
+const shotButtons = [...shotDialog.querySelectorAll('[data-shot-action]')];
+let shotFrames, shotBusy = false, shotStopped = false, shotPainting = null;
+const shotKeys = new Map(), shotTracks = new Map(), shotApproved = new Map();
+function shotCanvas(w, h, from){
+  const c = document.createElement('canvas');
+  c.width = w; c.height = h;
+  if(from) c.getContext('2d').drawImage(from, 0, 0, w, h);
+  return c;
+}
+function shotPixels(image, w, h){
+  return shotCanvas(w, h, image).getContext('2d').getImageData(0, 0, w, h);
+}
+function shotGray(image, w, h){
+  const { data } = shotPixels(image, w, h);
+  return Float32Array.from({ length: w * h }, (_, i) => .299 * data[4*i] + .587 * data[4*i+1] + .114 * data[4*i+2]);
+}
+function resetShotTools(){
+  if(shotFrames === frames) return;
+  shotFrames = frames;
+  shotKeys.clear(); shotTracks.clear(); shotApproved.clear();
+}
+function shotRange(){
+  return readBatchRange() || { a: 0, b: frames.length - 1, count: frames.length };
+}
+function closestShotKey(map, i){
+  let best;
+  for(const key of map.keys()) if(best === undefined || Math.abs(i-key) < Math.abs(i-best)) best = key;
+  return best;
+}
+function shotMaskAt(i){
+  const key = shotKeys.get(i);
+  if(key) return key;
+  const track = shotTracks.get(i);
+  if(!track || track.uncertain) return null;
+  const base = shotKeys.get(track.key);
+  const c = shotCanvas(base.width, base.height);
+  c.getContext('2d').drawImage(base, track.x * base.width, track.y * base.height);
+  return c;
+}
+function shotNote(text){
+  shotStatus.textContent = text;
+  setStatus(text);
+}
+function shotTick(){ return new Promise(resolve => setTimeout(resolve, 0)); }
+function openShotTools(){
+  resetShotTools();
+  if(!frames.length || selectedIndex === null || isBusyForSave() || shotDialog.open) return;
+  const r = shotRange();
+  shotNote('Frame ' + selectedIndex + ' · processing range ' + r.a + '–' + r.b +
+    ' · ' + shotKeys.size + ' mask keyframes · ' + shotApproved.size + ' approved looks');
+  shotDialog.showModal();
+}
+byId('shotToolsBtn').onclick = openShotTools;
+function stopShot(){
+  shotStopped = true;
+  if(window.drawThingsAPI) window.drawThingsAPI.cancel().catch(() => {});
+}
+byId('shotStop').onclick = stopShot;
+shotDialog.addEventListener('cancel', event => { if(shotBusy){ event.preventDefault(); stopShot(); } });
+byId('shotPaint').onclick = () => {
+  const mask = shotMaskAt(selectedIndex);
+  shotPainting = { i: selectedIndex, old: swapMask, oldFeather: swapMaskFeather };
+  shotDialog.close();
+  openMaskPainter();
+  swapMask = shotCanvas(maskBase.width, maskBase.height, mask);
+  maskShowSecond.disabled = true;
+  maskSecond = null;
+  maskInfo.textContent = 'Mask keyframe ' + selectedIndex;
+  renderMask();
+};
+byId('shotApprove').onclick = () => {
+  const f = frames[selectedIndex];
+  if(!f.replaced){ shotNote('Apply the approved result to this frame first.'); return; }
+  shotApproved.set(selectedIndex, shotCanvas(f.canvas.width, f.canvas.height, f.canvas));
+  shotNote('Approved frame ' + selectedIndex + ' as a reference.');
+};
+
+function maskSamples(mask, w, h){
+  const { data } = shotPixels(mask, w, h);
+  const points = [];
+  const step = Math.max(1, Math.floor(Math.sqrt(w*h / 600)));
+  for(let y = 2; y < h-2; y += step) for(let x = 2; x < w-2; x += step){
+    if(data[4*(y*w+x)+3] > 100) points.push([x,y]);
+  }
+  return points;
+}
+function matchShotMotion(previous, current, points, w, h, dx, dy){
+  let best = { x: 0, y: 0, score: Infinity };
+  for(let sy = -7; sy <= 7; sy++) for(let sx = -7; sx <= 7; sx++){
+    let cost = 0, n = 0;
+    for(const [px, py] of points){
+      const x = px+dx, y = py+dy, X = x+sx, Y = y+sy;
+      if(x < 1 || y < 1 || X < 1 || Y < 1 || x >= w-1 || X >= w-1 || y >= h-1 || Y >= h-1) continue;
+      const a = y*w+x, b = Y*w+X;
+      cost += Math.abs(previous[a]-current[b]) * .35 +
+        Math.abs(previous[a+1]-previous[a-1] - current[b+1]+current[b-1]) * .35 +
+        Math.abs(previous[a+w]-previous[a-w] - current[b+w]+current[b-w]) * .3;
+      n++;
+    }
+    if(n < points.length * .7) continue;
+    const score = cost / n + .15 * Math.hypot(sx, sy);
+    if(score < best.score) best = { x: sx, y: sy, score };
+  }
+  return best;
+}
+async function trackShot(r){
+  if(!shotKeys.size) throw new Error('Paint a mask keyframe first.');
+  shotTracks.clear();
+  const keys = [...shotKeys.keys()].sort((a,b) => a-b);
+  const base = frames[keys[0]].canvas;
+  const scale = 128 / Math.max(base.width, base.height);
+  const w = Math.max(24, Math.round(base.width * scale));
+  const h = Math.max(24, Math.round(base.height * scale));
+  const originals = new Map();
+  async function gray(i){
+    if(!originals.has(i)) originals.set(i, shotGray(await loadImage(frames[i].originalDataURL), w, h));
+    return originals.get(i);
+  }
+  for(const key of keys){
+    const points = maskSamples(shotKeys.get(key), w, h);
+    if(points.length < 4) throw new Error('The mask at frame ' + key + ' is too small to track reliably.');
+    for(const direction of [-1,1]){
+      let dx = 0, dy = 0;
+      for(let i = key+direction; i >= Math.min(r.a,key) && i <= Math.max(r.b,key); i += direction){
+        if(shotStopped || closestShotKey(shotKeys, i) !== key) break;
+        const m = matchShotMotion(await gray(i-direction), await gray(i), points, w, h, dx, dy);
+        dx += m.x; dy += m.y;
+        const uncertain = m.score > 21;
+        shotTracks.set(i, { key, x: dx/w, y: dy/h, uncertain });
+        frames[i].trackIssue = uncertain;
+        if(uncertain) break;
+        if(i % 4 === 0){ shotNote('Tracking frame ' + i + '…'); await shotTick(); }
+      }
+    }
+  }
+  for(let i = r.a; i <= r.b; i++) frames[i].trackIssue = !shotMaskAt(i);
+  return 'Tracked ' + [...shotTracks.values()].filter(t => !t.uncertain).length + ' frames. Repaint flagged frames to correct the track.';
+}
+
+function shotComposite(frame, replacement, mask){
+  if(!mask) return replacement;
+  const w = frame.width, h = frame.height;
+  const layer = shotCanvas(w, h, replacement), x = layer.getContext('2d');
+  x.globalCompositeOperation = 'destination-in';
+  x.drawImage(mask, 0, 0, w, h);
+  const out = shotCanvas(w, h, frame);
+  out.getContext('2d').drawImage(layer, 0, 0);
+  return out;
+}
+function shotColor(image, mask, w = 48, h = 48){
+  const { data } = shotPixels(image,w,h);
+  const alpha = mask && shotPixels(mask,w,h).data;
+  const sum = [0,0,0], sq = [0,0,0];
+  let total = 0;
+  for(let j=0;j<data.length;j+=4){
+    const weight = alpha ? alpha[j+3]/255 : 1;
+    total += weight;
+    for(let c=0;c<3;c++){ sum[c] += data[j+c]*weight; sq[c] += data[j+c]**2*weight; }
+  }
+  if(total < 1) return null;
+  return { mean: sum.map(v => v/total), dev: sq.map((v,c) => Math.sqrt(Math.max(1,v/total-(sum[c]/total)**2))) };
+}
+function matchShotColor(image, source, target, previous){
+  const params = target.mean.map((mean,c) => {
+    const gain = Math.max(.72, Math.min(1.38, target.dev[c]/source.dev[c]));
+    const bias = Math.max(-65, Math.min(65, mean-source.mean[c]*gain));
+    return previous ? [previous[c][0]*.65+gain*.35,previous[c][1]*.65+bias*.35] : [gain,bias];
   });
+  const c = shotCanvas(image.width,image.height,image), ctx = c.getContext('2d');
+  const pixels = ctx.getImageData(0,0,c.width,c.height);
+  for(let i=0;i<pixels.data.length;i+=4) for(let ch=0;ch<3;ch++){
+    pixels.data[i+ch] = pixels.data[i+ch]*params[ch][0]+params[ch][1];
+  }
+  ctx.putImageData(pixels,0,0);
+  return { c, params };
 }
+async function scanShot(r){
+  const w=64,h=48;
+  let previous;
+  let flagged=0;
+  for(let i=Math.max(0,r.a-1);i<=r.b&&!shotStopped;i++){
+    const f=frames[i], original=await loadImage(f.originalDataURL);
+    const a=shotPixels(original,w,h).data, b=shotPixels(f.canvas,w,h).data;
+    const mask=shotMaskAt(i), alpha=mask&&shotPixels(mask,w,h).data;
+    const delta=new Float32Array(a.length);
+    let outside=0,n=0,change=0,edgeChange=0,edges=0;
+    for(let j=0;j<a.length;j+=4){
+      for(let c=0;c<3;c++) delta[j+c]=b[j+c]-a[j+c];
+      const magnitude=(Math.abs(delta[j])+Math.abs(delta[j+1])+Math.abs(delta[j+2]))/3;
+      if(alpha && alpha[j+3]<12){ outside+=magnitude; n++; }
+      if(previous){
+        const jump=(Math.abs(delta[j]-previous.delta[j])+Math.abs(delta[j+1]-previous.delta[j+1])+Math.abs(delta[j+2]-previous.delta[j+2]))/3;
+        change+=jump;
+        if(alpha && ((alpha[j+3]>12 && alpha[j+3]<240) || (j% (w*4) < (w-1)*4 && Math.abs(alpha[j+3]-alpha[j+7])>80))){
+          edgeChange+=jump; edges++;
+        }
+      }
+    }
+    if(i>=r.a){
+      f.flickerIssue = [previous && (f.replaced || previous.edited) && change/(w*h)>12 ? 'Colour or edit jump' : '',
+        edges && edgeChange/edges>26 ? 'Unstable mask edge' : '', n && outside/n>5 ? 'Change outside mask' : ''].filter(Boolean).join(' · ');
+      if(f.flickerIssue || f.trackIssue) flagged++;
+    }
+    previous={delta,edited:f.replaced};
+    if(i%8===0) await shotTick();
+  }
+  return flagged + ' frames flagged for review.';
+}
+function renderShotFlags(){
+  for(const [i,f] of frames.entries()){
+    const thumb=filmstrip.children[i];
+    if(!thumb) continue;
+    const flag=[f.trackIssue?'Mask needs correction':'',f.flickerIssue].filter(Boolean).join(' · ');
+    thumb.classList.toggle('shot-flag',!!flag);
+    if(flag) thumb.dataset.shotFlag=flag;
+    else delete thumb.dataset.shotFlag;
+  }
+  byId('shotNext').disabled=!frames.some(f=>f.trackIssue||f.flickerIssue);
+}
+byId('shotNext').onclick = () => {
+  jumpReview(f => f.trackIssue||f.flickerIssue);
+  const f=frames[selectedIndex];
+  if(f) setStatus([f.trackIssue?'Mask needs correction':'',f.flickerIssue].filter(Boolean).join(' · '));
+};
 
+// Fill from neighbouring, unmasked observations first. Propagate nearby colour into
+// any holes for which the shot offers no clean observation.
+function fillShotHole(source, matte, donors, w, h){
+  const dst = new Uint8ClampedArray(source);
+  const pending = new Uint8Array(w*h);
+  const queue = new Int32Array(w*h);
+  let head=0, tail=0;
+  for(let i=0;i<w*h;i++){
+    const j=i*4;
+    if(matte[j+3]<20){ queue[tail++]=i; continue; }
+    const donor=donors.find(d=>d.mask[j+3]<20);
+    if(donor){ dst.set(donor.pixels.subarray(j,j+3),j); queue[tail++]=i; }
+    else pending[i]=1;
+  }
+  if(!tail) return null;
+  while(head<tail){
+    const i=queue[head++], x=i%w;
+    const adjacent=[x>0?i-1:-1,x<w-1?i+1:-1,i-w,i+w];
+    for(const n of adjacent){
+      if(!pending[n]) continue;
+      const j=n*4;
+      dst.set(dst.subarray(i*4,i*4+3),j);
+      pending[n]=0;
+      queue[tail++]=n;
+    }
+  }
+  return dst;
+}
+async function removeShotObject(i, image, mask){
+  const scale=Math.min(1,640/Math.max(image.width,image.height));
+  const w=Math.max(1,Math.round(image.width*scale)), h=Math.max(1,Math.round(image.height*scale));
+  const original=shotPixels(image,w,h);
+  const matte=shotPixels(mask,w,h).data;
+  const donors=[];
+  for(const offset of [-2,2,-5,5,-10,10]){
+    const other=frames[i+offset], otherMask=shotMaskAt(i+offset);
+    if(!other||!otherMask) continue;
+    const pixels=shotPixels(await loadImage(other.originalDataURL),w,h).data;
+    const donorMask=shotPixels(otherMask,w,h).data;
+    // Reject cutaways and camera moves by comparing visible surroundings.
+    let difference=0, samples=0;
+    for(let j=0;j<matte.length;j+=64){
+      if(matte[j+3]>20||donorMask[j+3]>20) continue;
+      difference+=(Math.abs(original.data[j]-pixels[j])+Math.abs(original.data[j+1]-pixels[j+1])+Math.abs(original.data[j+2]-pixels[j+2]))/3;
+      samples++;
+    }
+    if(samples && difference/samples<14) donors.push({pixels,mask:donorMask});
+  }
+  const filled=fillShotHole(original.data,matte,donors,w,h);
+  if(!filled) throw new Error('Leave some unpainted background or add a keyframe where the background is visible.');
+  original.data.set(filled);
+  const canvas=shotCanvas(w,h);
+  canvas.getContext('2d').putImageData(original,0,0);
+  return shotComposite(image,canvas,mask);
+}
+function restoreShotFrame(image, strength){
+  const c=shotCanvas(image.width,image.height,image), ctx=c.getContext('2d');
+  const w=c.width,h=c.height;
+  const pixels=ctx.getImageData(0,0,w,h), data=pixels.data;
+  const src=new Uint8ClampedArray(data);
+  for(let y=1;y<h-1;y++) for(let x=1;x<w-1;x++){
+    const i=(y*w+x)*4;
+    const neighbors=[i-4,i+4,i-4*w,i+4*w];
+    for(let ch=0;ch<3;ch++){
+      const p=i+ch;
+      let sum=src[p]*2, weights=2;
+      for(const neighbor of neighbors){
+        const n=neighbor+ch;
+        const delta=Math.abs(src[p]-src[n]);
+        if(delta>25) continue;
+        const weight=1-delta/26;
+        sum+=src[n]*weight; weights+=weight;
+      }
+      let value=src[p]+strength*(sum/weights-src[p]);
+      // Reduce small discontinuities at common codec block boundaries.
+      const bx=x%8, by=y%8;
+      const nx=bx===0?p-4:bx===7?p+4:-1;
+      const ny=by===0?p-4*w:by===7?p+4*w:-1;
+      if(nx>=0 && Math.abs(src[nx]-src[p])<16) value+=(src[nx]-src[p])*.16*strength;
+      if(ny>=0 && Math.abs(src[ny]-src[p])<16) value+=(src[ny]-src[p])*.16*strength;
+      data[p]=value;
+    }
+  }
+  ctx.putImageData(pixels,0,0);
+  return c;
+}
+function shotOffset(i){
+  const t=shotTracks.get(i);
+  return t&&!t.uncertain ? t : { key:i,x:0,y:0 };
+}
+function applyShotLook(image, approved, original, from, to, mask){
+  // Transfer the approved changes as a registered RGB difference.
+  const w=image.width,h=image.height;
+  const c=shotCanvas(w,h,image), ctx=c.getContext('2d');
+  const ref=shotCanvas(w,h), src=shotCanvas(w,h);
+  const dx=(to.x-from.x)*w,dy=(to.y-from.y)*h;
+  ref.getContext('2d').drawImage(approved,dx,dy,w,h);
+  src.getContext('2d').drawImage(original,dx,dy,w,h);
+  const a=ref.getContext('2d').getImageData(0,0,w,h).data;
+  const b=src.getContext('2d').getImageData(0,0,w,h).data;
+  const out=ctx.getImageData(0,0,w,h);
+  for(let j=0;j<out.data.length;j+=4){
+    if(a[j+3]===0||b[j+3]===0) continue;
+    for(let ch=0;ch<3;ch++) out.data[j+ch]+=a[j+ch]-b[j+ch];
+  }
+  ctx.putImageData(out,0,0);
+  return shotComposite(image,c,mask);
+}
+
+async function editShot(action,r,undo){
+  const useMask=shotMaskMode.checked||action==='remove';
+  if(useMask && !shotKeys.size) throw new Error('Paint a mask keyframe and track it across the range.');
+  const generate=action==='generate'||action==='retry';
+  if((action==='look'||generate)&&!shotApproved.size) throw new Error('Approve an edited frame first.');
+  if(generate && (!window.drawThingsAPI || !dtPrompt.value.trim())) throw new Error('Set a Draw Things prompt before generating.');
+  const reference=frames[selectedIndex].canvas;
+  const target=action==='color'?shotColor(reference,useMask?shotMaskAt(selectedIndex):null):null;
+  if(action==='color'&&useMask&&!shotMaskAt(selectedIndex)) throw new Error('Track or paint a mask on the colour reference frame.');
+  let smooth, skipped=0;
+  const originals=new Map();
+  const seed=dtSeedValue()<0?Math.floor(Math.random()*2147483647):dtSeedValue();
+  for(let i=r.a;i<=r.b&&!shotStopped;i++){
+    const frame=frames[i], image=frame.canvas;
+    if(action==='retry'&&!frame.flickerIssue&&frame.review!=='failed') continue;
+    const mask=useMask?shotMaskAt(i):null;
+    if(useMask&&!mask){ frame.trackIssue=true; skipped++; continue; }
+    let output;
+    shotNote('Processing frame '+i+' of '+r.b+'…');
+    if(action==='color'){
+      const stats=shotColor(image,mask);
+      if(!stats||!target){ skipped++; continue; }
+      const match=matchShotColor(image,stats,target,smooth);
+      smooth=match.params;
+      output=shotComposite(image,match.c,mask);
+    } else if(action==='restore'){
+      const strength=Number(byId('shotRestoreStrength').value)/100;
+      output=shotComposite(image,restoreShotFrame(image,strength),mask);
+    } else if(action==='remove'){
+      output=await removeShotObject(i,image,mask);
+    } else {
+      const key=closestShotKey(shotApproved,i);
+      if(shotApproved.has(i)) continue;
+      if(!originals.has(key)) originals.set(key,await loadImage(frames[key].originalDataURL));
+      output=applyShotLook(image,shotApproved.get(key),originals.get(key),shotOffset(key),shotOffset(i),mask);
+      if(generate){
+        const result=await dtRunOne(i,seed,'shot',output);
+        if(shotStopped||result.cancelled) break;
+        if(!result.ok){
+          markReview(i,'failed');
+          dtFailed.add(i);
+          dtRetrySeed=seed;
+          if(!undo.length) throw new Error(result.error);
+          skipped++;
+          continue;
+        }
+        output=shotComposite(image,await loadImage(result.dataURL),mask);
+        markReview(i,'');
+        dtFailed.delete(i);
+      }
+    }
+    if(shotStopped) break;
+    undo.push(snapshotFrame(i));
+    drawOnFrame(i,output,generate?'drawthings':action);
+    saveDirty.add(i);
+    await shotTick();
+  }
+  return 'Edited ' + undo.length + ' frames' + (skipped ? ' · '+skipped+' skipped or failed' : '') + '.';
+}
+
+for(const button of shotButtons) button.onclick=async()=>{
+  if(shotBusy||batchRunning||dtBusy) return;
+  const action=button.dataset.shotAction;
+  const undo=[];
+  shotBusy=true; shotStopped=false;
+  shotDialog.querySelectorAll('button:not(#shotStop)').forEach(b=>b.disabled=true);
+  byId('shotStop').disabled=false;
+  resetBtn.disabled=true;
+  try{
+    const r=shotRange();
+    const message=action==='track'?await trackShot(r):action==='scan'?await scanShot(r):await editShot(action,r,undo);
+    shotNote((shotStopped?'Stopped. ':'')+message);
+  } catch(err){
+    shotNote('Shot tools: '+err.message);
+  } finally{
+    shotBusy=false;
+    rememberEdit(undo);
+    renderShotFlags();
+    updateReplacedCount();
+    updateSelectedPanel();
+    shotDialog.querySelectorAll('button:not(#shotStop)').forEach(b=>b.disabled=false);
+    byId('shotStop').disabled=true;
+    resetBtn.disabled=false;
+  }
+};
+
+window.frameBenchShotReady = true;
+updateEditButtons();
 checkForSavedSession();
 </script>
 
--- main.js
+++ main.js
@@ -381,7 +381,7 @@
     separator + pad(tcFrames % nominal);
 }
 
-function exportFinish(event, { jobId, fps, format, audioPath, audioStart, keepAudio = true, includeTimecode }) {
+function exportFinish(event, { jobId, fps, format, audioPath, audioStart, keepAudio = true, includeTimecode, upscale }) {
   const job = exportJobs.get(jobId);
   if (!job) return Promise.resolve({ ok: false, error: 'Export was cancelled.' });
   const ffmpeg = findFfmpeg();
@@ -398,12 +398,13 @@
   args.push('-map', '0:v:0');
   if (hasAudio) args.push('-map', '1:a:0?');
   const colour = ['-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-color_range', 'tv'];
+  const dimensions = upscale ? 'iw*2:ih*2:flags=lanczos:' : '';
   if (isMov) {
-    args.push('-vf', 'scale=out_color_matrix=bt709:out_range=tv,format=yuv422p10le',
+    args.push('-vf', 'scale=' + dimensions + 'out_color_matrix=bt709:out_range=tv,format=yuv422p10le',
       '-c:v', 'prores_ks', '-profile:v', '3', '-vendor', 'apl0', ...colour);
     if (hasAudio) args.push('-c:a', 'pcm_s16le');
   } else {
-    args.push('-vf', 'scale=trunc(iw/2)*2:trunc(ih/2)*2:out_color_matrix=bt709:out_range=tv,format=yuv420p',
+    args.push('-vf', 'scale=' + (dimensions || 'trunc(iw/2)*2:trunc(ih/2)*2:') + 'out_color_matrix=bt709:out_range=tv,format=yuv420p',
       '-c:v', 'libx264', '-preset', 'medium', '-crf', '16', ...colour, '-movflags', '+faststart');
     if (hasAudio) args.push('-c:a', 'aac', '-b:a', '256k');
   }
FRAMEBENCH_SHOT_PATCH
if /usr/bin/patch -d "$DEST" -p0 -f --dry-run < "$SHOT_PATCH" >/dev/null 2>&1; then
  /usr/bin/patch -d "$DEST" -p0 -f < "$SHOT_PATCH"
elif ! /usr/bin/patch -d "$DEST" -p0 -f -R --dry-run < "$SHOT_PATCH" >/dev/null 2>&1; then
  alert "The shot tools update could not be applied. Your installed app was kept."
  exit 1
fi
SAVE_PATCH="$WORK/framebench-save-dialog.patch"
/bin/cat > "$SAVE_PATCH" <<'FRAMEBENCH_SAVE_PATCH'
--- main.js
+++ main.js
@@ -321,9 +321,17 @@
   if (!findFfmpeg()) return { ok: false, error: 'The video tool (FFmpeg) is missing from this copy of Frame Bench. Run the Update file again.' };
   const isMov = format !== 'mp4';
   const win = BrowserWindow.fromWebContents(event.sender);
+  const filename = (path.basename(suggestedName || '') || 'Frame Bench export') + (isMov ? '.mov' : '.mp4');
+  let folder = os.homedir();
+  try {
+    const movies = app.getPath('movies');
+    if (fs.statSync(movies).isDirectory()) folder = movies;
+  } catch {
+    // The native Movies folder may be unavailable. Start in the user's home folder.
+  }
   const choice = await dialog.showSaveDialog(win, {
     title: 'Export video',
-    defaultPath: path.join(app.getPath('movies'), (suggestedName || 'Frame Bench export') + (isMov ? '.mov' : '.mp4')),
+    defaultPath: path.join(folder, filename),
     filters: [isMov ? { name: 'ProRes movie', extensions: ['mov'] } : { name: 'MP4 video', extensions: ['mp4'] }],
   });
   if (choice.canceled || !choice.filePath) return { ok: false, cancelled: true };
FRAMEBENCH_SAVE_PATCH
if /usr/bin/patch -d "$DEST" -p0 -f --dry-run < "$SAVE_PATCH" >/dev/null 2>&1; then
  /usr/bin/patch -d "$DEST" -p0 -f < "$SAVE_PATCH"
elif ! /usr/bin/patch -d "$DEST" -p0 -f -R --dry-run < "$SAVE_PATCH" >/dev/null 2>&1; then
  alert "The export save dialog update could not be applied. Your installed app was kept."
  exit 1
fi
CONFORM_PATCH="$WORK/framebench-resolve-conform.patch"
/bin/cat > "$CONFORM_PATCH" <<'FRAMEBENCH_CONFORM_PATCH'
--- index.html
+++ index.html
@@ -1240,6 +1240,8 @@
       <label><input id="exportUpscale" type="checkbox"> Upscale 2× (Lanczos)</label>
       <label><input id="exportAudio" type="checkbox" checked> Keep original audio if present</label>
       <label><input id="exportTimecode" type="checkbox" checked> Include source timecode if available (MOV)</label>
+      <label><input id="exportConform" type="checkbox"> Create Resolve timeline (.fcpxml)</label>
+      <output id="exportConformHint"></output>
       <output id="exportSummary"></output>
       <div class="review-actions"><button value="cancel">Cancel</button><button value="save" class="primary">Choose save location…</button></div>
     </form>
@@ -4367,7 +4369,7 @@
   player.muted = true;
   try{
     if(!(await chooseExport())) return;
-    const { fps, from, count, sourceFrames } = exportPlan();
+    const { fps, from, count, sourceFrames, trimHead, trimTail } = exportPlan();
     const extracted = new Map(frames.map(f => [Math.round((f.time - from) * fps), f.canvas]));
     const sourceCanvas = document.createElement('canvas');
     sourceCanvas.width = frames[0].canvas.width;
@@ -4401,9 +4403,15 @@
     // The original clip's sound, trimmed to the same stretch of time.
     let audioPath = '';
     const isVideoSource = currentVideoFile && currentVideoFile.type && currentVideoFile.type.startsWith('video/');
+    const wantsConform = !byId('exportConform').disabled && byId('exportConform').checked;
     const includeTimecode = format === 'mov' && exportTimecode.checked;
-    if((exportAudio.checked || includeTimecode) && (isVideoSource || (currentVideoFile && !currentVideoFile.type))){
-      audioPath = window.exportAPI.pathForFile(currentVideoFile);
+    const source = currentVideoFile ? window.exportAPI.pathForFile(currentVideoFile) : '';
+    const conform = wantsConform ? {
+      source, sourceDuration: video.duration, trimHead, trimTail,
+      width: sourceCanvas.width, height: sourceCanvas.height,
+    } : undefined;
+    if(wantsConform || ((exportAudio.checked || includeTimecode) && (isVideoSource || (currentVideoFile && !currentVideoFile.type)))){
+      audioPath = source;
       if(!audioPath && currentVideoFile.size){
         showExportProgress('Copying the clip\'s sound…', 0.5);
         const ext = ((currentVideoFile.name || '').match(/\.[^.]+$/) || ['.mov'])[0];
@@ -4412,13 +4420,17 @@
     }
     if(exportStopped) throw new Error('stopped');
     showExportProgress('Step 2 of 2 — building the video…', 0.5);
-    const result = await window.exportAPI.finish({ jobId: exportJob, fps, format, audioPath, audioStart: from, keepAudio: exportAudio.checked, includeTimecode, upscale: byId('exportUpscale').checked });
+    const result = await window.exportAPI.finish({ jobId: exportJob, fps, format, audioPath, audioStart: from, keepAudio: exportAudio.checked, includeTimecode, upscale: byId('exportUpscale').checked, conform });
     if(!result.ok) throw new Error(result.error);
     const name = result.outPath.split('/').pop();
     showExportProgress(`Saved "${name}" — ${count} frames at ${fps} fps${result.timecode ? ` · timecode ${result.timecode}` : ''}.`, 1, true);
     exportRevealBtn.style.display = '';
-    exportRevealBtn.onclick = () => window.exportAPI.reveal(result.outPath);
-    setStatus(`Exported ${name}.`);
+    exportRevealBtn.onclick = () => window.exportAPI.reveal(result.xmlPath || result.outPath);
+    const status = result.xmlPath ? `Exported ${name} and Resolve timeline.`
+      : result.xmlError ? `Exported ${name}. Timeline could not be written: ${result.xmlError}`
+      : `Exported ${name}.`;
+    if(result.xmlPath || result.xmlError) showExportProgress(status, 1, true);
+    setStatus(status);
   } catch(err){
     const message = exportStopped ? 'Export stopped.' : 'Export failed: ' + err.message;
     setStatus(message);
@@ -4746,11 +4758,19 @@
   const from = scope === 'whole' ? 0 : Math.max(0, start - handles / fps);
   const to = scope === 'whole' ? duration : Math.min(duration, end + handles / fps);
   const count = Math.max(1, scope === 'whole' ? Math.ceil((to - from) * fps - 1e-6) : Math.round((to - from) * fps));
-  return { fps, from, count, sourceFrames: scope === 'whole' || handles > 0 };
+  const trimHead = edited ? Math.round((start - from) * fps) : 0;
+  const trimTail = edited ? Math.max(0, count - trimHead - (last - first + 1)) : 0;
+  return { fps, from, count, trimHead, trimTail, sourceFrames: scope === 'whole' || handles > 0 };
 }
 function refreshExportSummary(){
   exportHandles.disabled = exportScope.value !== 'edited';
   exportTimecode.disabled = exportFormat.value !== 'mov';
+  const conformOption = byId('exportConform');
+  const sourcePath = currentVideoFile && window.exportAPI?.pathForFile(currentVideoFile);
+  conformOption.disabled = exportFormat.value !== 'mov' || exportScope.value !== 'edited' || !sourcePath;
+  byId('exportConformHint').textContent = conformOption.disabled
+    ? 'Resolve timeline requires ProRes, Edited range, and an original clip linked on disk.'
+    : 'Timeline includes the original clip with the edit in place. Handles stay available in the MOV.';
   const { count, fps } = exportPlan();
   byId('exportSummary').textContent = count + ' frames · ' + (count / fps).toFixed(2) + 's · ' +
     (exportFormat.value === 'mp4' ? 'H.264 MP4' : 'ProRes 422 HQ MOV') + ' · ' +
--- main.js
+++ main.js
@@ -2,6 +2,7 @@
 const path = require('path');
 const fs = require('fs');
 const os = require('os');
+const { pathToFileURL } = require('url');
 const { spawn, spawnSync } = require('child_process');
 
 function createWindow(){
@@ -389,7 +390,82 @@
     separator + pad(tcFrames % nominal);
 }
 
-function exportFinish(event, { jobId, fps, format, audioPath, audioStart, keepAudio = true, includeTimecode, upscale }) {
+function writeResolveTimeline({ ffmpeg, destination, source, fps, width, height, sourceDuration, patchOffset, patchFrames, trimHead, trimTail, upscale, timecode }) {
+  const probe = spawnSync(ffmpeg, ['-hide_banner', '-i', source], {
+    encoding: 'utf8', timeout: 4000, maxBuffer: 1024 * 1024,
+  });
+  if (!/Stream #.*Video:/.test(probe.stderr || '')) throw new Error('The original clip could not be read.');
+  const audio = /Stream #.*Audio:/.test(probe.stderr);
+  const sourceTC = sourceTimecode(ffmpeg, source, 0, fps);
+  const sourceStart = timecodeFrames(sourceTC, fps);
+  const patchStart = timecodeFrames(timecode, fps);
+  const total = Math.max(Math.round(sourceDuration * fps), patchOffset + patchFrames - trimTail);
+  const cutIn = patchOffset + trimHead;
+  const cutLength = patchFrames - trimHead - trimTail;
+  const cutOut = cutIn + cutLength;
+  if (!Number.isSafeInteger(total) || cutIn < 0 || cutLength <= 0 || cutOut > total || !width || !height) {
+    throw new Error('The timeline range is invalid.');
+  }
+  // Use the exact export rate, including decimal rates, for every timeline position.
+  const rateString = String(fps);
+  const precision = rateString.split('.')[1]?.length || 0;
+  const denominator = 10 ** precision;
+  const numerator = Math.round(fps * denominator);
+  const seconds = frame => frame ? `${frame * denominator}/${numerator}s` : '0s';
+  const escape = value => String(value).replace(/[&<>"']/g, ch => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&apos;'}[ch]));
+  const asset = (id, file, start, count, format, hasAudio) =>
+    `<asset id="${id}" name="${escape(path.basename(file))}" start="${seconds(start)}" duration="${seconds(count)}" hasVideo="1" hasAudio="${hasAudio ? 1 : 0}" format="${format}"><media-rep kind="original-media" src="${escape(pathToFileURL(file).href)}"/></asset>`;
+  const clip = (id, name, offset, start, count) =>
+    `<asset-clip ref="${id}" name="${escape(name)}" offset="${seconds(sourceStart + offset)}" start="${seconds(start)}" duration="${seconds(count)}"/>`;
+  const base = path.basename(source);
+  const patch = path.basename(destination);
+  const entries = [];
+  if (cutIn) entries.push(clip('r3', base, 0, sourceStart, cutIn));
+  entries.push(clip('r4', patch, cutIn, patchStart + trimHead, cutLength));
+  if (cutOut < total) entries.push(clip('r3', base, cutOut, sourceStart + cutOut, total - cutOut));
+  const mode = sourceTC?.includes(';') ? 'DF' : 'NDF';
+  const size = upscale ? 2 : 1;
+  const patchProbe = spawnSync(ffmpeg, ['-hide_banner', '-i', destination], { encoding: 'utf8', timeout: 4000, maxBuffer: 1024 * 1024 });
+  const xml = `<?xml version="1.0" encoding="UTF-8"?>
+<!DOCTYPE fcpxml>
+<fcpxml version="1.10">
+  <resources>
+    <format id="r1" frameDuration="${seconds(1)}" width="${width}" height="${height}"/>
+    <format id="r2" frameDuration="${seconds(1)}" width="${width * size}" height="${height * size}"/>
+    ${asset('r3', source, sourceStart, total, 'r1', audio)}
+    ${asset('r4', destination, patchStart, patchFrames, 'r2', /Stream #.*Audio:/.test(patchProbe.stderr || ''))}
+  </resources>
+  <library><event name="FrameBench"><project name="${escape(path.parse(destination).name)}">
+    <sequence format="r1" duration="${seconds(total)}" tcStart="${seconds(sourceStart)}" tcFormat="${mode}">
+      <spine>
+        ${entries.join('\n        ')}
+      </spine>
+    </sequence>
+  </project></event></library>
+</fcpxml>
+`;
+  const stem = path.join(path.dirname(destination), path.parse(destination).name);
+  for (let suffix = 0; ; suffix++) {
+    const xmlPath = stem + (suffix ? ` (${suffix + 1})` : '') + '.fcpxml';
+    try {
+      fs.writeFileSync(xmlPath, xml, { flag: 'wx' });
+      return xmlPath;
+    } catch (error) {
+      if (error.code !== 'EEXIST') throw error;
+    }
+  }
+}
+
+function timecodeFrames(timecode, fps) {
+  if (!timecode) return 0;
+  const [hours, minutes, seconds, frames] = timecode.split(/[:;]/).map(Number);
+  const totalMinutes = hours * 60 + minutes;
+  const nominal = Math.round(fps);
+  const drop = timecode.includes(';') ? (nominal === 60 ? 4 : 2) : 0;
+  return (totalMinutes * 60 + seconds) * nominal + frames - drop * (totalMinutes - Math.floor(totalMinutes / 10));
+}
+
+function exportFinish(event, { jobId, fps, format, audioPath, audioStart, keepAudio = true, includeTimecode, upscale, conform }) {
   const job = exportJobs.get(jobId);
   if (!job) return Promise.resolve({ ok: false, error: 'Export was cancelled.' });
   const ffmpeg = findFfmpeg();
@@ -399,6 +475,9 @@
   const args = ['-y', '-hide_banner', '-framerate', rate, '-i', path.join(job.dir, 'f%06d.png')];
   if (!ffmpeg) return Promise.resolve({ ok: false, error: 'The video tool (FFmpeg) is unavailable.' });
   const sourceExists = audioPath && fs.existsSync(audioPath);
+  if (sourceExists && fs.existsSync(job.outPath) && fs.realpathSync(audioPath) === fs.realpathSync(job.outPath)) {
+    return Promise.resolve({ ok: false, error: 'Choose a destination different from the original clip.' });
+  }
   const offset = Math.max(0, Number(audioStart) || 0);
   const hasAudio = keepAudio && sourceExists;
   const timecode = isMov && includeTimecode && sourceExists ? sourceTimecode(ffmpeg, audioPath, offset, Number(rate)) : null;
@@ -435,7 +514,21 @@
       const outPath = job.outPath;
       fs.rmSync(job.dir, { recursive: true, force: true });
       exportJobs.delete(jobId);
-      if (code === 0) resolve({ ok: true, outPath, timecode });
+      if (code === 0) {
+        let xmlPath, xmlError;
+        if (isMov && conform) {
+          try {
+            if (!sourceExists || !conform.source || conform.source !== audioPath) throw new Error('Open the original clip from disk to create a timeline.');
+            xmlPath = writeResolveTimeline({
+              ...conform, ffmpeg, destination: outPath, fps: Number(rate),
+              patchOffset: Math.round(offset * Number(rate)), patchFrames: job.count, upscale, timecode,
+            });
+          } catch (error) {
+            xmlError = error.message;
+          }
+        }
+        resolve({ ok: true, outPath, timecode, xmlPath, xmlError });
+      }
       else resolve({ ok: false, error: job.cancelled ? 'Export stopped.' : 'FFmpeg could not finish: ' + log.split('\n').filter(Boolean).slice(-3).join(' ') });
     });
   });
FRAMEBENCH_CONFORM_PATCH
if /usr/bin/patch -d "$DEST" -p0 -f --dry-run < "$CONFORM_PATCH" >/dev/null 2>&1; then
  /usr/bin/patch -d "$DEST" -p0 -f < "$CONFORM_PATCH"
elif ! /usr/bin/patch -d "$DEST" -p0 -f -R --dry-run < "$CONFORM_PATCH" >/dev/null 2>&1; then
  alert "The Resolve timeline update could not be applied. Your installed app was kept."
  exit 1
fi
# Add the MiniMax H3 prompt builder to the staged reference library.
H3_PATCH="$WORK/framebench-h3.patch"
/bin/cat > "$H3_PATCH" <<'FRAMEBENCH_H3_PATCH'
--- index.html
+++ index.html
@@ -881,6 +881,50 @@
   #shotStatus{font-size:12px;color:var(--dim);}
   .frame-thumb.shot-flag{outline:2px solid var(--amber);outline-offset:-2px;}
   .frame-thumb.shot-flag::before{content:'!';position:absolute;top:1px;right:2px;padding:0 4px;color:var(--bg);background:var(--amber);z-index:4;}
+  .cam-tabs{flex-wrap:wrap;}
+  #h3Form{display:grid;gap:12px;max-width:760px;}
+  #h3Form label{display:grid;gap:5px;}
+  #h3Form input,#h3Form textarea,#h3Form select{
+    box-sizing:border-box;width:100%;padding:8px;color:inherit;
+    background:var(--panel);border:1px solid var(--line);border-radius:7px;font:inherit;
+  }
+  #h3Form textarea{resize:vertical;}
+  .h3-shot-options{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,240px),1fr));gap:12px;}
+  #h3Form select{color-scheme:dark;}
+  .h3-shot-options>div{min-width:0;}
+  .h3-visual-picker{margin-top:6px;}
+  .h3-style-options{grid-column:1/-1;}
+  .h3-style-options>label{max-width:320px;}
+  .h3-style-options .h3-examples{
+    grid-template-columns:repeat(auto-fit,minmax(min(100%,210px),1fr));gap:10px;
+  }
+  .h3-style-options .h3-examples button{font-size:13px;padding:7px;}
+  .h3-style-options .h3-examples small{color:var(--dim);font-size:11px;line-height:1.35;}
+  .h3-visual-picker summary{cursor:pointer;display:flex;align-items:center;gap:8px;color:var(--text);font-size:12px;}
+  .h3-visual-picker summary span{text-decoration:underline;text-underline-offset:3px;}
+  .h3-visual-picker summary canvas{width:80px;flex:none;}
+  .h3-visual-picker canvas{display:block;width:100%;height:auto;border-radius:5px;}
+  .h3-examples{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:6px;padding-top:6px;}
+  .h3-examples button{display:grid;align-content:start;gap:4px;text-align:left;white-space:normal;font-size:11px;padding:5px;}
+  .h3-examples button[aria-pressed="true"]{border-color:var(--amber);box-shadow:inset 0 0 0 1px var(--amber);}
+  .h3-reference{display:grid;grid-template-columns:minmax(0,1fr) auto;align-items:end;gap:8px;margin-bottom:8px;}
+  .h3-template-group,.h3-template-card{
+    display:grid;gap:9px;min-width:0;margin:0;padding:10px;border:1px solid var(--line);border-radius:8px;
+  }
+  .h3-template-group legend{padding:0 4px;font-weight:650;}
+  .h3-template-card{margin:6px 0;background:var(--panel);}
+  .h3-template-grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,190px),1fr));gap:8px;}
+  #h3Form [hidden]{display:none;}
+  .h3-card-head,.h3-card-actions{display:flex;flex-wrap:wrap;align-items:center;gap:8px;}
+  .h3-card-head{justify-content:space-between;}
+  .h3-card-actions{align-items:end;}
+  #h3Form .h3-preserve fieldset,#h3Form fieldset.h3-preserve{
+    display:flex;flex-wrap:wrap;gap:6px 12px;border:0;padding:0;margin:0;min-width:0;
+  }
+  #h3Form .h3-preserve label{display:flex;align-items:center;gap:5px;}
+  #h3Form .h3-preserve input{width:auto;margin:0;}
+  #h3Form fieldset>button{justify-self:start;}
+  #h3Status{margin-left:8px;}
 </style>
 </head>
 <body>
@@ -931,6 +975,7 @@
       <button class="cam-tab" role="tab" data-tab="camera">Camera</button>
       <button class="cam-tab" role="tab" data-tab="prompts">Prompt library</button>
       <button class="cam-tab" role="tab" data-tab="guides">Prompt guides</button>
+      <button class="cam-tab" id="h3Tab" role="tab" data-tab="h3" aria-controls="h3SidebarBody">MiniMax H3</button>
       <button class="cam-tab" role="tab" data-tab="poses">Poses</button>
     </div>
   </div>
@@ -938,6 +983,142 @@
     <div class="cam-sidebar-panel" id="cameraSidebarBody" role="tabpanel"></div>
     <div class="cam-sidebar-panel" id="promptsSidebarBody" role="tabpanel"></div>
     <div class="cam-sidebar-panel" id="promptGuidesBody" role="tabpanel"></div>
+    <div class="cam-sidebar-panel" id="h3SidebarBody" role="tabpanel" aria-labelledby="h3Tab">
+      <form id="h3Form">
+        <div>
+          <p>In Draw Things, choose MiniMax H3 [ref2va] and add your images to the Moodboard in this order.</p>
+          <div id="h3References"></div>
+          <button id="h3AddReference" type="button">Add image reference</button>
+        </div>
+        <fieldset class="h3-template-group">
+          <legend>Action</legend>
+          <div class="h3-template-grid">
+            <label>Action template<select name="actionPreset"></select></label>
+            <label>Subject<input name="actionSubject" placeholder="The courier or &lt;Picture 1&gt;"></label>
+          </div>
+          <label>Action details <textarea name="action" rows="2" placeholder="Stops beside the counter and looks up."></textarea></label>
+        </fieldset>
+        <fieldset class="h3-template-group">
+          <legend>Shot sequence</legend>
+          <div class="h3-card-actions">
+            <label>Sequence template<select id="h3Sequence"></select></label>
+            <button id="h3ApplySequence" type="button">Add sequence</button>
+          </div>
+          <div id="h3Shots"></div>
+          <button id="h3AddShot" type="button">Add shot</button>
+        </fieldset>
+        <div class="h3-shot-options">
+          <div><label>Framing
+            <select name="framing">
+              <option value="">No preference</option>
+              <option>Extreme wide shot</option>
+              <option>Wide shot</option>
+              <option>Full-body shot</option>
+              <option>Medium wide shot</option>
+              <option>Medium shot</option>
+              <option>Medium close-up</option>
+              <option>Close-up</option>
+              <option>Extreme close-up</option>
+              <option>Over-the-shoulder shot</option>
+              <option>Point-of-view shot</option>
+            </select>
+          </label></div>
+          <div><label>Camera movement
+            <select name="movement">
+              <option value="">No preference</option>
+              <option>Locked-off camera</option>
+              <option>Slow push in</option>
+              <option>Slow pull back</option>
+              <option>Pan left</option>
+              <option>Pan right</option>
+              <option>Tilt up</option>
+              <option>Tilt down</option>
+              <option>Track alongside the subject</option>
+              <option>Follow behind the subject</option>
+              <option>Orbit around the subject</option>
+              <option>Handheld follow</option>
+              <option>Crane up</option>
+            </select>
+          </label></div>
+          <div><label>Lighting
+            <select name="lighting">
+              <option value="">No preference</option>
+              <option>Soft morning light</option>
+              <option>Bright daylight</option>
+              <option>Overcast daylight</option>
+              <option>Golden-hour light</option>
+              <option>Blue-hour light</option>
+              <option>Soft window light</option>
+              <option>Warm practical lights</option>
+              <option>Low-key lighting</option>
+              <option>High-key lighting</option>
+              <option>Neon lighting</option>
+              <option>Moonlight</option>
+            </select>
+          </label></div>
+          <div><label>Visual style
+            <select name="look">
+              <option value="">No preference</option>
+              <option>Naturalistic</option>
+              <option>Cinematic realism</option>
+              <option>Muted colors</option>
+              <option>Warm tones</option>
+              <option>Cool tones</option>
+              <option>High contrast</option>
+              <option>Soft contrast</option>
+              <option>35 mm film look</option>
+              <option>Black and white</option>
+              <option>Documentary realism</option>
+              <option>Stylized animation</option>
+            </select>
+          </label></div>
+        </div>
+        <fieldset class="h3-template-group">
+          <legend>Dialogue</legend>
+          <div id="h3Dialogue"></div>
+          <button id="h3AddDialogue" type="button">Add dialogue line</button>
+        </fieldset>
+        <fieldset class="h3-template-group">
+          <legend>Sound and music</legend>
+          <fieldset class="h3-preserve">
+            <legend>Ambience presets</legend>
+            <label><input name="ambiencePreset" type="checkbox" value="Quiet room tone">Quiet room tone</label>
+            <label><input name="ambiencePreset" type="checkbox" value="Café chatter">Café chatter</label>
+            <label><input name="ambiencePreset" type="checkbox" value="Rain">Rain</label>
+            <label><input name="ambiencePreset" type="checkbox" value="City traffic">City traffic</label>
+            <label><input name="ambiencePreset" type="checkbox" value="Wind">Wind</label>
+            <label><input name="ambiencePreset" type="checkbox" value="Forest ambience">Forest ambience</label>
+            <label><input name="ambiencePreset" type="checkbox" value="Ocean waves">Ocean waves</label>
+            <label><input name="ambiencePreset" type="checkbox" value="Crowd murmur">Crowd murmur</label>
+          </fieldset>
+          <label>Additional ambience<input name="ambience" placeholder="e.g. Low ventilation hum"></label>
+          <div id="h3Sounds"></div>
+          <button id="h3AddSound" type="button">Add sound cue</button>
+          <div class="h3-template-grid">
+            <label>Music preset
+              <select name="musicPreset">
+                <option value="">No preference</option>
+                <option>No music</option>
+                <option>Sparse solo piano</option>
+                <option>Soft ambient synth</option>
+                <option>Acoustic guitar</option>
+                <option>Light orchestral score</option>
+                <option>Tense percussion</option>
+              </select>
+            </label>
+            <label>Additional music direction<input name="music" placeholder="e.g. Slow tempo, no swell"></label>
+          </div>
+          <label>Additional dialogue or sound direction<textarea name="cues" rows="2"></textarea></label>
+        </fieldset>
+        <label>Draw Things prompt
+          <textarea id="h3Output" rows="8" readonly></textarea>
+        </label>
+        <div>
+          <button id="h3Copy" type="button" disabled>Copy prompt</button>
+          <span id="h3Status" role="status"></span>
+        </div>
+      </form>
+    </div>
     <div class="cam-sidebar-panel" id="posesSidebarBody" role="tabpanel"></div>
   </div>
 </section>
@@ -2042,7 +2223,471 @@
   }
 
   // --- Full-window reference library: tabs + open/close ---
+  const h3Form = document.getElementById('h3Form');
+  const h3References = document.getElementById('h3References');
+  const h3AddReference = document.getElementById('h3AddReference');
+  const h3Shots = document.getElementById('h3Shots');
+  const h3Dialogue = document.getElementById('h3Dialogue');
+  const h3Sounds = document.getElementById('h3Sounds');
+  const h3Output = document.getElementById('h3Output');
+  const h3Copy = document.getElementById('h3Copy');
+  const h3Status = document.getElementById('h3Status');
+  const h3Field = name => h3Form.elements.namedItem(name).value.trim();
+
+  const h3Roles = {
+    'Character identity': ['face','hairstyle','body shape','expression'],
+    Wardrobe: ['outfit','fabric','colors','accessories'],
+    Prop: ['shape','material','colors','markings'],
+    Location: ['layout','architecture','furnishings','colors'],
+    Composition: ['framing','subject placement','foreground','background'],
+    'Visual style': ['palette','lighting','texture','rendering style']
+  };
+  const h3Actions = {
+    'Enter and stop': 'The subject enters the scene, then stops.',
+    'Turn and react': 'The subject turns toward the source of the movement and reacts.',
+    Sit: 'The subject lowers into a seat and settles.',
+    Stand: 'The subject rises to their feet and steadies.',
+    'Pick up an object': 'The subject reaches for the object, picks it up, and holds it.',
+    'Walk past camera': 'The subject walks toward the camera and passes beside it.',
+    'Reveal something': 'The subject moves aside to reveal what was hidden.'
+  };
+  const h3Sequences = {
+    'One continuous shot': ['One continuous shot without a cut.'],
+    'Wide shot → close-up': ['Wide shot establishing the subject and setting.','Cut to a close-up of the subject.'],
+    'Reveal → reaction': ['Reveal what the subject sees.','Cut to the subject’s reaction.'],
+    'Two-person conversation': ['Two-shot establishing both speakers.','Over-the-shoulder shot on the first speaker.','Reverse over-the-shoulder shot on the other speaker.']
+  };
+
+  function h3Options(options, empty){
+    return '<option value="">' + empty + '</option>' +
+      options.map(option => '<option>' + option + '</option>').join('');
+  }
+
+  function h3Card(container, title, content){
+    const row = document.createElement('div');
+    row.className = 'h3-template-card';
+    row.innerHTML = '<div class="h3-card-head"><strong></strong><button type="button" data-remove>Remove</button></div>' + content;
+    row.querySelector('strong').textContent = title;
+    row.querySelector('[data-remove]').addEventListener('click', () => {
+      const focus = (row.nextElementSibling || row.previousElementSibling)?.querySelector('input,select,textarea')
+        || container.nextElementSibling;
+      row.remove();
+      updateH3Prompt();
+      focus?.focus();
+    });
+    container.appendChild(row);
+    return row;
+  }
+
+  function addH3Reference(focus = false){
+    if(h3References.children.length >= 9) return;
+    const row = h3Card(h3References,'',
+      '<label>Reference role<select>' + h3Options(Object.keys(h3Roles),'Custom / choose a role') + '</select></label>' +
+      '<div class="h3-preserve"></div>' +
+      '<label>Reference details<input type="text" placeholder="Optional with a role, e.g. the courier’s blue coat"></label>');
+    const select = row.querySelector('select');
+    select.addEventListener('change', () => {
+      const choices = row.querySelector('.h3-preserve');
+      const attributes = h3Roles[select.value] || [];
+      choices.innerHTML = attributes.length ? '<fieldset><legend>Preserve</legend>' +
+        attributes.map(value => '<label><input type="checkbox" value="' + value + '">' + value + '</label>').join('') +
+        '</fieldset>' : '';
+      updateH3Prompt();
+    });
+    updateH3Prompt();
+    if(focus) select.focus();
+  }
+
+  function addH3Shot(description = '', focus = false){
+    const row = h3Card(h3Shots,'',
+      '<label>Shot direction<textarea rows="2" placeholder="Describe the framing, action or cut."></textarea></label>' +
+      '<div class="h3-card-actions"><button type="button" data-up>Move up</button><button type="button" data-down>Move down</button></div>');
+    row.querySelector('textarea').value = description;
+    row.querySelector('[data-up]').addEventListener('click', () => {
+      if(row.previousElementSibling) h3Shots.insertBefore(row,row.previousElementSibling);
+      updateH3Prompt();
+      (row.querySelector('[data-up]:not(:disabled)') || row.querySelector('[data-down]')).focus();
+    });
+    row.querySelector('[data-down]').addEventListener('click', () => {
+      if(row.nextElementSibling) h3Shots.insertBefore(row.nextElementSibling,row);
+      updateH3Prompt();
+      (row.querySelector('[data-down]:not(:disabled)') || row.querySelector('[data-up]')).focus();
+    });
+    if(focus) row.querySelector('textarea').focus();
+  }
+
+  function addH3Dialogue(){
+    const row = h3Card(h3Dialogue,'Dialogue line',
+      '<div class="h3-template-grid"><label>Speaker<select data-speaker></select></label>' +
+      '<label>Language<select data-language>' + h3Options(['English','Arabic','Spanish','French','German','Italian','Portuguese','Hindi','Mandarin Chinese','Japanese','Korean','Other'],'Choose language') + '</select></label>' +
+      '<label data-other hidden>Language name<input type="text"></label>' +
+      '<label>Delivery<select data-delivery>' + h3Options(['Calmly','Softly','Excitedly','Nervously','Angrily','Whispering','Shouting'],'No preference') + '</select></label>' +
+      '<label>Voice position<select data-position><option>On-screen</option><option>Off-screen</option></select></label></div>' +
+      '<label>Spoken line<textarea rows="2" placeholder="Enter the exact words."></textarea></label>');
+    row.querySelector('[data-language]').value = 'English';
+    row.querySelector('[data-language]').addEventListener('change', () => {
+      row.querySelector('[data-other]').hidden = row.querySelector('[data-language]').value !== 'Other';
+      updateH3Prompt();
+    });
+    updateH3Prompt();
+    row.querySelector('[data-speaker]').focus();
+  }
+
+  function addH3Sound(){
+    const row = h3Card(h3Sounds,'Sound cue',
+      '<div class="h3-template-grid"><label>Sound<select>' +
+      h3Options(['Footsteps','Doorbell','Door opening','Door closing','Object lands','Glass clink','Phone rings','Thunder','Crowd applause'],'Choose a sound') +
+      '</select></label><label>Time in seconds <input type="number" min="0" step="0.1" placeholder="Optional"></label></div>');
+    updateH3Prompt();
+    row.querySelector('select').focus();
+  }
+
+  function updateH3Prompt(){
+    const rows = Array.from(h3References.children);
+    const references = rows.map((row, index) => {
+      const tag = '<Picture ' + (index + 1) + '>';
+      row.querySelector('strong').textContent = tag;
+      const remove = row.querySelector('[data-remove]');
+      remove.disabled = rows.length === 1;
+      remove.setAttribute('aria-label','Remove picture ' + (index + 1));
+      const role = row.querySelector('select').value.toLowerCase();
+      const detail = row.querySelector('input[type="text"]').value.trim().replace(/[.!?]+$/, '');
+      const retain = Array.from(row.querySelectorAll('input:checked'), input => input.value);
+      return role || detail ? 'Use ' + tag + ' for ' + [role, detail].filter(Boolean).join(' — ') +
+        (retain.length ? ', preserving ' + retain.join(', ') : '') + '.' : '';
+    }).filter(Boolean);
+    const shotRows = Array.from(h3Shots.children);
+    const shots = shotRows.map((row,index) => {
+      row.querySelector('strong').textContent = 'Shot ' + (index + 1);
+      row.querySelector('[data-up]').disabled = index === 0;
+      row.querySelector('[data-down]').disabled = index === shotRows.length - 1;
+      const description = row.querySelector('textarea').value.trim();
+      return description && '[Shot ' + (index + 1) + '] ' + description;
+    }).filter(Boolean);
+    const speakers = new Map();
+    const dialogue = Array.from(h3Dialogue.children, row => {
+      const select = row.querySelector('[data-speaker]');
+      const previous = select.value;
+      if(!select.options.length || select.pictureRows?.some((reference,index) => reference !== rows[index]) ||
+        select.pictureRows?.length !== rows.length){
+        const retained = select.pictureRows?.[Number(previous) - 1];
+        select.innerHTML = '<option value="lead">Lead character</option><option value="second">Second character</option>' +
+          '<option value="narrator">Narrator</option>' +
+          rows.map((_, index) => '<option value="' + (index + 1) + '">Picture ' + (index + 1) + '</option>').join('');
+        select.pictureRows = rows;
+        select.value = retained && rows.includes(retained) ? String(rows.indexOf(retained) + 1) :
+          /^[a-z]+$/.test(previous) ? previous : 'lead';
+      }
+      const line = row.querySelector('textarea').value.trim();
+      const language = row.querySelector('[data-language]').value;
+      const spokenLanguage = language === 'Other' ? row.querySelector('[data-other] input').value.trim() : language;
+      if(!line || !spokenLanguage) return '';
+      const speaker = select.value;
+      if(!speakers.has(speaker)) speakers.set(speaker,speakers.size + 1);
+      const name = /^\d+$/.test(speaker) ? 'The character from <Picture ' + speaker + '>' : select.selectedOptions[0].textContent;
+      const descriptors = [
+        row.querySelector('[data-position]').value === 'Off-screen' && 'off-screen',
+        row.querySelector('[data-delivery]').value.toLowerCase()
+      ].filter(Boolean).join(', ');
+      return name + ' (S' + speakers.get(speaker) + ') speaks' + (descriptors ? ' (' + descriptors + ')' : '') +
+        ', <d>[' + spokenLanguage + '] ' + line + (/[.!?؟。！？…]$/.test(line) ? '' : '.') + '</d>';
+    }).filter(Boolean);
+    const sounds = Array.from(h3Sounds.children, row => {
+      const sound = row.querySelector('select').value;
+      const time = row.querySelector('input');
+      return sound && (time.value && time.validity.valid ? 'At ' + time.value + 's, include ' + sound.toLowerCase() + '.' : sound + '.');
+    }).filter(Boolean);
+    const action = h3Actions[h3Field('actionPreset')]?.replace('The subject',() => h3Field('actionSubject') || 'The subject');
+    const customAction = h3Field('action');
+    const camera = [h3Field('framing'),h3Field('movement')].filter(Boolean).join(', ');
+    const shotDirection = [
+      action, customAction, ...shots,
+      camera && 'Camera: ' + camera,
+      h3Field('lighting') && 'Lighting: ' + h3Field('lighting'),
+      h3Field('look') && 'Visual style: ' + h3Field('look'),
+      ...dialogue, ...sounds, h3Field('cues')
+    ].filter(Boolean);
+    const ambience = Array.from(h3Form.querySelectorAll('[name="ambiencePreset"]:checked'), input => input.value);
+    if(h3Field('ambience')) ambience.push(h3Field('ambience'));
+    const musicPreset = h3Field('musicPreset');
+    const music = musicPreset === 'No music' ? musicPreset : [musicPreset,h3Field('music')].filter(Boolean).join('. ');
+    h3Output.value = (action || customAction || shots.length) && references.length === rows.length ? [
+      references.join('\n'), shotDirection.join('\n'),
+      ambience.length && 'Overall soundscape: ' + ambience.join(', '),
+      music && 'Background music: ' + music
+    ].filter(Boolean).join('\n\n') : '';
+    h3AddReference.disabled = rows.length >= 9;
+    h3Copy.disabled = !h3Output.value;
+    h3Status.textContent = '';
+  }
+
+  const h3ActionPreset = h3Form.elements.namedItem('actionPreset');
+  h3ActionPreset.innerHTML = h3Options(Object.keys(h3Actions),'Custom / choose an action');
+  const h3Sequence = document.getElementById('h3Sequence');
+  h3Sequence.innerHTML = h3Options(Object.keys(h3Sequences),'Choose a sequence');
+  document.getElementById('h3ApplySequence').addEventListener('click', () => {
+    const sequence = h3Sequences[h3Sequence.value];
+    if(!sequence) return;
+    sequence.forEach(description => addH3Shot(description));
+    updateH3Prompt();
+  });
+  document.getElementById('h3AddShot').addEventListener('click', () => {
+    addH3Shot('',true);
+    updateH3Prompt();
+  });
+  document.getElementById('h3AddDialogue').addEventListener('click', addH3Dialogue);
+  document.getElementById('h3AddSound').addEventListener('click', addH3Sound);
+  h3Form.addEventListener('input', updateH3Prompt);
+  h3Form.addEventListener('submit', event => event.preventDefault());
+  h3AddReference.addEventListener('click', () => addH3Reference(true));
+  h3Copy.addEventListener('click', async () => {
+    const prompt = h3Output.value;
+    try {
+      await navigator.clipboard.writeText(prompt);
+      if(h3Output.value === prompt) h3Status.textContent = 'Prompt copied.';
+    } catch {
+      h3Output.focus();
+      h3Output.select();
+      h3Status.textContent = 'Press ⌘C to copy the selected prompt.';
+    }
+  });
+  addH3Reference();
+
+  // Keep the subject and setting consistent so each treatment can be compared.
+  const h3Framing = [[.58,80,48],[.84,80,48],[1.15,80,48],[1.65,80,41],[2.2,80,35],[3,80,31],[4.2,80,27],[7,80,26],[1.45,88,40],[1,87,43]];
+  const h3Moves = [
+    [0,0,1,'Hold'],[0,0,1.55,'Closer'],[0,0,.7,'Farther'],
+    [32,0,1,'← Pan'],[-32,0,1,'Pan →'],[0,25,1,'↑ Tilt'],[0,-25,1,'↓ Tilt'],
+    [-24,0,1,'Track →'],[0,0,1.3,'Follow'],[0,0,1,'Orbit'],[0,0,1.22,'Handheld'],[0,30,.8,'↑ Crane']
+  ];
+  // Sky, distant hills, ground, coat, light color, light position, shadow strength.
+  const h3Lighting = [
+    ['#e7bca0','#797a8b','#687975','#377d91','#ffe5b5',36,.2],
+    ['#83c8ee','#507b9b','#64854c','#28778a','#fff9d7',115,.28],
+    ['#a7aeb4','#79858c','#6b756d','#52717a','#e0e7eb',77,.06],
+    ['#ed9865','#aa626b','#775b48','#32757a','#ffbd6a',26,.34],
+    ['#45557f','#566484','#444e66','#49748f','#8bb5ef',108,.17],
+    ['#6a707b','#535a68','#4d555d','#427d89','#e3f6ff',25,.40],
+    ['#504152','#534450','#514044','#725345','#ffd693',130,.35],
+    ['#222532','#30323c','#252a31','#305663','#f5ce9e',34,.64],
+    ['#e1e6e7','#bbc7d0','#b1c3c2','#69a2ac','#ffffff',80,.04],
+    ['#24182f','#4c285f','#302344','#7148a0','#fb64cf',126,.36],
+    ['#14243f','#283e5b','#2a3c52','#45678b','#c3dcff',112,.45]
+  ];
+  // Treatment cues accompany the images because some styles overlap in practice.
+  const h3StyleExamples = [
+    ['Balanced daylight and lifelike colors', '#98c9e1','#718ca1','#76905f','#336e86','#fff4db'],
+    ['Wide crop, teal shadows and amber highlights', '#1d3442','#224954','#24545a','#142b38','#ffb451'],
+    ['Quiet, desaturated colors', '#b2b5b2','#888b8d','#828980','#737f81','#e3dfd6'],
+    ['Amber light and golden earth tones', '#ffab55','#bd6f4c','#a37342','#984237','#ffe189'],
+    ['Blue light and slate shadows', '#649ce7','#465e9f','#394f76','#274b99','#c9e9ff'],
+    ['Bright whites against deep, hard shadows', '#f8e8c7','#151e36','#191f26','#07141f','#fffef4'],
+    ['Lifted shadows and gentle tonal transitions', '#d7ced1','#aeb2bf','#b0b7b2','#8796a6','#f2ebe8'],
+    ['Visible grain, warm highlights and dark corners', '#dec49f','#77766d','#70765d','#45675e','#ffe4ab'],
+    ['Grayscale, with a full range of tones', '#ddd','#777','#555','#333','#fff'],
+    ['Available light and off-center framing', '#b6bdc1','#7e8892','#7d846d','#685b43','#dfe3e2'],
+    ['Bold outlines, bright colors and flat shading', '#76d9ff','#956cd2','#64ae65','#167ee2','#fff387']
+  ];
+
+  function drawH3Example(canvas, kind, index, t = 0){
+    const c = canvas.getContext('2d');
+    c.setTransform(2,0,0,2,0,0);
+    c.clearRect(0,0,160,90);
+    if(index < 0){
+      c.fillStyle = '#283345';
+      c.fillRect(0,0,160,90);
+      c.strokeStyle = '#a5b4c8';
+      c.setLineDash([4,4]);
+      c.strokeRect(22,15,116,60);
+      c.setLineDash([]);
+      return;
+    }
+    c.save();
+    if(kind === 'look' && index === 8) c.filter = 'grayscale(1)';
+    const style = kind === 'look' ? h3StyleExamples[index] : null;
+    const lighting = h3Lighting[kind === 'lighting' ? index : 0];
+    const [sky,hills,ground,coat,light] = style ? style.slice(1) : lighting;
+    const lamp = style && index === 9 ? 118 : lighting[5];
+    const shadow = style && index === 5 ? .82 : style && index === 6 ? .04 : lighting[6];
+    const animation = style && index === 10;
+    const rect = (x,y,w,h,color) => { c.fillStyle=color; c.fillRect(x,y,w,h); };
+    const oval = (x,y,rx,ry,color) => {
+      c.beginPath(); c.ellipse(x,y,rx,ry,0,0,Math.PI*2); c.fillStyle=color; c.fill();
+    };
+    const shape = (points,color) => {
+      c.beginPath(); c.moveTo(...points[0]);
+      points.slice(1).forEach(point => c.lineTo(...point));
+      c.closePath(); c.fillStyle=color; c.fill();
+      if(animation){ c.strokeStyle='#243151'; c.lineWidth=1.25; c.stroke(); }
+    };
+    const movement = kind === 'movement' ? h3Moves[index] : null;
+    const [zoom,x,y] = kind === 'framing' ? h3Framing[index] : style && index === 9 ? [1.34,68,43] : [1,80,45];
+    const [dx,dy,z] = movement || [0,0,1];
+    const scale = zoom * (1 + (z - 1) * t);
+    const orbit = movement && index === 9 ? Math.sin(t*Math.PI)*24 : 0;
+    const shake = movement && index === 10 ? Math.sin(t*34)*2 : 0;
+    const gradient = c.createLinearGradient(0,0,0,90);
+    gradient.addColorStop(0,sky); gradient.addColorStop(1,light);
+    rect(0,0,160,90,animation ? sky : gradient);
+    c.translate(80+dx*t+orbit+shake,45+dy*t+shake);
+    c.scale(scale,scale);
+    c.translate(-x,-y);
+    oval(lamp,13,index === 10 && kind === 'lighting' ? 7 : 11,8,light);
+    shape([[-100,57],[22,31],[49,44],[95,29],[173,52],[260,42],[260,140],[-100,140]],hills);
+    rect(-100,58,360,100,ground);
+    shape([[68,56],[94,56],[148,150],[-2,150]],'#a58b76');
+    rect(104,40,36,25,'#9b6b59');
+    shape([[99,42],[122,28],[145,42]],'#483c46');
+    rect(125,48,8,10,light);
+    rect(108,49,9,16,'#53464b');
+    rect(34,41,3,24,'#55484a');
+    oval(35,38,11,14,'#4c6863');
+
+    const walking = movement && (index === 7 || index === 8 || index === 10);
+    const stride = walking ? Math.sin(t*22)*4 : 0;
+    const subjectX = walking && index === 7 ? 24*t : walking ? 4*t : 0;
+    c.translate(subjectX-orbit*.75,0);
+    const shadowWidth = (80-lamp)*.54;
+    shape([[75,67],[86,67],[84+shadowWidth,79],[72+shadowWidth,79]],'rgba(11,16,28,'+shadow+')');
+    if(!(kind === 'framing' && index === 9)){
+      const back = movement && index === 8;
+      shape([[74,47],[85,47],[85+stride,69],[81+stride,69],[79,55],[77-stride,69],[73-stride,69]],'#303e51');
+      shape([[74,32],[84,32],[90,48],[87,50],[84,43],[86,53],[73,53],[74,42],[71,50],[68,48]],coat);
+      oval(79,26,6,8,'#48343d');
+      if(!back){
+        oval(79,27,4.5,5.9,'#e8ab89');
+        oval(77.5,26.5,.55,.65,'#322e37');
+        oval(81,26.5,.55,.65,'#322e37');
+        rect(78,30,2,0.6,'#9b4e54');
+      } else {
+        rect(75,35,8,11,'#684a40');
+      }
+      shape([[74,25],[74,21],[79,18],[84,21],[85,24],[80,22]],'#4b363d');
+    } else {
+      shape([[113,90],[120,72],[131,64],[135,67],[131,74],[144,68],[151,90]],'#e8ab89');
+    }
+    if(kind === 'framing' && index === 8){
+      oval(37,38,12,15,'#473644');
+      shape([[12,92],[15,62],[27,49],[48,50],[59,63],[62,92]],'#345069');
+    }
+    c.restore();
+    if(kind === 'lighting'){
+      const glow = c.createRadialGradient(lamp,19,1,lamp,19,95);
+      glow.addColorStop(0,light+'70'); glow.addColorStop(1,light+'00');
+      rect(0,0,160,90,glow);
+    }
+    if(style && index === 1){
+      rect(0,0,160,10,'#10151c');
+      rect(0,80,160,10,'#10151c');
+    }
+    if(style && index === 7){
+      const vignette = c.createRadialGradient(80,42,32,80,42,94);
+      vignette.addColorStop(0,'#2b211400'); vignette.addColorStop(1,'#2b2114b0');
+      rect(0,0,160,90,vignette);
+      let seed = 12;
+      for(let i=0;i<1500;i++){
+        seed = (Math.imul(seed,1664525)+1013904223) >>> 0;
+        rect((seed & 65535)/409.6,(seed >>> 16)/728,1,1,i%2?'#fff5':'#17223755');
+      }
+    }
+    if(movement){
+      rect(0,72,160,18,'#111a2ad9');
+      c.font = '600 10px sans-serif';
+      c.textAlign = 'center';
+      c.fillStyle = '#fff';
+      c.fillText(movement[3],80,84);
+    }
+  }
+
+  h3Form.querySelectorAll('.h3-shot-options select').forEach(select => {
+    const picker = document.createElement('details');
+    picker.className = 'h3-visual-picker';
+    const summary = document.createElement('summary');
+    const preview = document.createElement('canvas');
+    preview.width = 320;
+    preview.height = 180;
+    preview.setAttribute('aria-hidden','true');
+    const label = document.createElement('span');
+    summary.append(preview,label);
+    picker.appendChild(summary);
+    select.closest('label').after(picker);
+
+    const grid = document.createElement('div');
+    grid.className = 'h3-examples';
+    picker.appendChild(grid);
+    const thumbnails = [];
+    const kind = select.name;
+    if(kind === 'look') select.closest('label').parentElement.classList.add('h3-style-options');
+    const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)');
+    function thumbnail(canvas,index){
+      drawH3Example(canvas,kind,index);
+      if(kind !== 'movement' || index < 1) return;
+      let frame;
+      const stop = () => { cancelAnimationFrame(frame); drawH3Example(canvas,kind,index); };
+      const play = () => {
+        if(reducedMotion.matches) return;
+        cancelAnimationFrame(frame);
+        const start = performance.now();
+        const tick = now => {
+          const progress = ((now-start)%2200)/1800;
+          drawH3Example(canvas,kind,index,Math.min(1,progress));
+          frame = requestAnimationFrame(tick);
+        };
+        frame = requestAnimationFrame(tick);
+      };
+      return {play,stop};
+    }
+    let selectionAnimation;
+    function refresh(){
+      selectionAnimation?.stop();
+      selectionAnimation = thumbnail(preview,select.selectedIndex-1);
+      if(summary.matches(':hover, :focus-visible')) selectionAnimation?.play();
+      label.textContent = 'Browse '+select.closest('label').firstChild.textContent.trim().toLowerCase()+' examples';
+      thumbnails.forEach((item,i) => item.setAttribute('aria-pressed',String(i===select.selectedIndex)));
+    }
+    Array.from(select.options).forEach((option,i) => {
+      const card = document.createElement('button');
+      card.type = 'button';
+      const canvas = document.createElement('canvas');
+      canvas.width = 320;
+      canvas.height = 180;
+      canvas.setAttribute('aria-hidden','true');
+      const caption = document.createElement('span');
+      caption.textContent = option.textContent;
+      card.append(canvas,caption);
+      if(kind === 'look' && i > 0){
+        const cue = document.createElement('small');
+        cue.textContent = h3StyleExamples[i-1][0];
+        card.appendChild(cue);
+      }
+      const motion = thumbnail(canvas,i-1);
+      if(motion){
+        card.addEventListener('pointerenter',motion.play);
+        card.addEventListener('pointerleave',motion.stop);
+        card.addEventListener('focus',motion.play);
+        card.addEventListener('blur',motion.stop);
+        picker.addEventListener('toggle',() => { if(!picker.open) motion.stop(); });
+      }
+      card.addEventListener('click',() => {
+        select.selectedIndex = i;
+        select.dispatchEvent(new Event('input',{bubbles:true}));
+        refresh();
+        picker.open = false;
+        summary.focus();
+      });
+      grid.appendChild(card);
+      thumbnails.push(card);
+    });
+    summary.addEventListener('pointerenter',() => selectionAnimation?.play());
+    summary.addEventListener('pointerleave',() => selectionAnimation?.stop());
+    summary.addEventListener('focus',() => selectionAnimation?.play());
+    summary.addEventListener('blur',() => selectionAnimation?.stop());
+    select.addEventListener('change',refresh);
+    refresh();
+  });
+
   const referenceTitles = {
+    h3: ['MiniMax H3 Ref2VA', 'Build a reference-to-video prompt for Draw Things.'],
     camera: ['Camera positions', 'A visual guide to framing, angles, viewpoints, and lens choices.'],
     prompts: ['Prompt library', 'Model-specific starting points you can copy, adapt, and save.'],
     guides: ['Prompt guides', 'Practical guidance for creating, editing, and using references with each model.'],
@@ -2058,6 +2703,7 @@
     document.getElementById('cameraSidebarBody').classList.toggle('active', tab === 'camera');
     document.getElementById('promptsSidebarBody').classList.toggle('active', tab === 'prompts');
     document.getElementById('promptGuidesBody').classList.toggle('active', tab === 'guides');
+    document.getElementById('h3SidebarBody').classList.toggle('active', tab === 'h3');
     document.getElementById('posesSidebarBody').classList.toggle('active', tab === 'poses');
     document.querySelector('.cam-sidebar-body').scrollTop = 0;
     document.getElementById('referenceTitle').textContent = referenceTitles[tab][0];
FRAMEBENCH_H3_PATCH
if /usr/bin/patch -d "$DEST" -p0 -f --dry-run < "$H3_PATCH" >/dev/null 2>&1; then
  /usr/bin/patch -d "$DEST" -p0 -f < "$H3_PATCH"
elif ! /usr/bin/patch -d "$DEST" -p0 -f -R --dry-run < "$H3_PATCH" >/dev/null 2>&1; then
  alert "The MiniMax H3 prompt builder could not be applied. Your installed app was kept."
  exit 1
fi
SETTINGS_PATCH="$WORK/reelshift-settings.patch"
/bin/cat > "$SETTINGS_PATCH" <<'REELSHIFT_SETTINGS_PATCH'
--- index.html
+++ index.html
@@ -3,7 +3,7 @@
 <head>
 <meta charset="UTF-8">
 <meta name="viewport" content="width=device-width, initial-scale=1.0">
-<title>Frame Bench</title>
+<title>ReelShift</title>
 <script src="./vendor/jszip.min.js"></script>
 <script src="./vendor/gif.js"></script>
 <style>
@@ -305,7 +305,7 @@
 
 
 
-  /* Frame Bench 1.2 — a spacious, task-led editing workspace. */
+  /* ReelShift 1.2 — a spacious, task-led editing workspace. */
   :root{
     --bg:#f3f0e9;
     --panel:#fffefa;
@@ -347,7 +347,7 @@
   .brand-mark span:nth-child(2){height:20px;}
   .brand-mark span:nth-child(3){height:15px;opacity:.82;}
   .brand-copy h1{font-size:17px;line-height:1.1;letter-spacing:-.035em;margin:0;font-weight:720;}
-  .brand-dot{color:var(--amber);}
+  .brand-accent{color:var(--amber);}
   .brand-copy>span{display:block;margin-top:4px;color:var(--dim);font-size:8px;font-weight:700;letter-spacing:.15em;}
   .header-actions{display:flex;align-items:center;justify-content:flex-end;gap:10px;min-width:0;}
   .reference-tools{display:flex;align-items:center;gap:4px;}
@@ -925,6 +925,15 @@
   #h3Form .h3-preserve input{width:auto;margin:0;}
   #h3Form fieldset>button{justify-self:start;}
   #h3Status{margin-left:8px;}
+  .settings-dialog{box-sizing:border-box;width:min(480px,calc(100vw - 32px));max-height:calc(100vh - 32px);padding:20px;}
+  .settings-header,.settings-row{display:flex;align-items:center;justify-content:space-between;gap:12px;flex-wrap:wrap;}
+  .settings-header h2,.settings-dialog h3,.settings-dialog p{margin:0;}
+  .settings-section{display:grid;gap:10px;border-top:1px solid var(--line);padding-top:14px;margin-top:14px;}
+  .settings-section h3{font-size:14px;}
+  .settings-section p{font-size:12px;color:var(--dim);}
+  .settings-dialog .autosave-toggle{font-size:inherit;color:var(--text);}
+  .settings-dialog #themePicker{font-size:inherit;max-width:100%;}
+  .save-hint:empty{display:none;}
 </style>
 </head>
 <body>
@@ -935,7 +944,7 @@
       <div class="brand-lockup">
         <div class="brand-mark" aria-hidden="true"><span></span><span></span><span></span></div>
         <div class="brand-copy">
-          <h1>Frame<span class="brand-dot">·</span>Bench</h1>
+          <h1>Reel<span class="brand-accent">Shift</span></h1>
           <span>STANDALONE FRAME STUDIO</span>
         </div>
       </div>
@@ -944,20 +953,13 @@
           <button id="cameraMenuBtn" class="utility-button" title="Camera position reference"><span aria-hidden="true">⌖</span>Camera</button>
           <button id="promptsMenuBtn" class="utility-button" title="Saved prompts"><span aria-hidden="true">✳</span>Prompts</button>
           <button id="posesMenuBtn" class="utility-button" title="SDXL pose keywords"><span aria-hidden="true">◉</span>Poses</button>
-          <button id="shortcutsBtn" class="utility-button" title="Keyboard shortcuts (press ?)"><span aria-hidden="true">⌨</span>Keys</button>
         </div>
         <span class="header-divider" aria-hidden="true"></span>
         <div class="save-control">
           <button id="saveBtn" disabled>Save progress</button>
-          <button id="saveHistoryBtn" title="Restore a recent save">Saved versions…</button>
-          <span id="saveHint" class="save-hint"></span>
-          <label class="autosave-toggle" title="Save your work automatically every 2 minutes"><input type="checkbox" id="autosaveToggle" checked> Auto-save</label>
+          <span id="saveHint" class="save-hint" role="status"></span>
         </div>
-        <select id="themePicker" aria-label="Colour theme" title="Colour theme">
-          <option value="violet">Obsidian Violet</option>
-          <option value="blue">Midnight Blue</option>
-          <option value="pink">Black Cherry</option>
-        </select>
+        <button id="settingsBtn" type="button" class="utility-button" aria-haspopup="dialog"><span aria-hidden="true">⚙</span>Settings</button>
         <button id="resetBtn" class="open-clip-button">Open video or image…</button>
       </div>
     </header>
@@ -1410,6 +1412,33 @@
     </form>
     <div id="previewViewport"><canvas id="reviewCanvas"></canvas></div>
   </dialog>
+  <dialog id="settingsPage" class="feature-dialog settings-dialog" aria-labelledby="settingsTitle">
+    <div class="settings-header">
+      <h2 id="settingsTitle">Settings</h2>
+      <form method="dialog"><button autofocus>Done</button></form>
+    </div>
+    <section class="settings-section" aria-labelledby="appearanceTitle">
+      <h3 id="appearanceTitle">Appearance</h3>
+      <div class="settings-row">
+        <label for="themePicker">Colour theme</label>
+        <select id="themePicker">
+          <option value="violet">Obsidian Violet</option>
+          <option value="blue">Midnight Blue</option>
+          <option value="pink">Black Cherry</option>
+        </select>
+      </div>
+    </section>
+    <section class="settings-section" aria-labelledby="savingTitle">
+      <h3 id="savingTitle">Saving and recovery</h3>
+      <label class="autosave-toggle"><input type="checkbox" id="autosaveToggle" checked aria-describedby="autosaveHelp"> Auto-save</label>
+      <p id="autosaveHelp">Save changed work every two minutes.</p>
+      <div><button id="saveHistoryBtn" type="button" title="Restore a recent save">Saved versions…</button></div>
+    </section>
+    <section class="settings-section" aria-labelledby="helpTitle">
+      <h3 id="helpTitle">Help</h3>
+      <div><button id="shortcutsBtn" type="button" title="Keyboard shortcuts (press ?)">Keyboard shortcuts…</button></div>
+    </section>
+  </dialog>
   <dialog id="savedVersions" class="feature-dialog" aria-label="Saved versions">
     <form method="dialog"><button>Close</button></form>
     <div id="savedVersionList"></div>
@@ -1476,7 +1505,7 @@
 <script>
 // --- Camera position reference sidebar ---
 // Small self-contained module: data + inline SVG diagrams, independent of
-// the rest of Frame Bench's state.
+// the rest of ReelShift's state.
 (function(){
   const NS = 'http://www.w3.org/2000/svg';
   const W = 120, H = 84; // larger diagrams for the full-window reference library
@@ -2959,6 +2988,8 @@
   setStatus(`Detected ${fps} fps from this clip.`);
 });
 
+const settingsPage = document.getElementById('settingsPage');
+document.getElementById('settingsBtn').addEventListener('click', () => settingsPage.showModal());
 const themePicker = document.getElementById('themePicker');
 const savedTheme = localStorage.getItem('frameBenchTheme');
 if (Array.from(themePicker.options).some(option => option.value === savedTheme)) {
@@ -3203,7 +3234,7 @@
       try{ gif.render(); } catch(err){ reject(err); }
     });
 
-    downloadBlob(blob, 'frame-bench-' + orderedIndices.length + 'frames.gif');
+    downloadBlob(blob, 'reelshift-' + orderedIndices.length + 'frames.gif');
     setStatus('GIF saved with ' + orderedIndices.length + ' frames.');
   } catch(err){
     setStatus('Could not build GIF: ' + err.message);
@@ -3436,6 +3467,7 @@
 }
 
 window.addEventListener('paste', e => {
+  if(settingsPage.open) return;
   const items = e.clipboardData && e.clipboardData.items;
   if(!items) return;
   for(const item of items){
@@ -3770,7 +3802,7 @@
     window.frameBenchMetaDirty = false;
     lastSavedAt = Date.now();
     updateSaveHint();
-    if(!auto) setStatus('Progress saved — Frame Bench will offer to resume it next time you open it.');
+    if(!auto) setStatus('Progress saved — ReelShift will offer to resume it next time you open it.');
   } catch(err){
     savedFramesRef = null;   // next save writes everything again
     if(!auto) setStatus('Could not save: ' + err.message);
@@ -4728,7 +4760,7 @@
               return ((x - fx) ** 2 + (y - fy) ** 2) < ((bx - fx) ** 2 + (by - fy) ** 2) ? f : best;
             });
           } else {
-            setBatchStatus(`Frame ${i} has more than one face — pick the one to replace. Frame Bench will follow that face through the rest of the range.`, true);
+            setBatchStatus(`Frame ${i} has more than one face — pick the one to replace. ReelShift will follow that face through the rest of the range.`, true);
             const chosen = await pickFaceFromList(faces);
             if(!chosen){ batchCancelled = true; break; }
             face = chosen;
@@ -5010,7 +5042,7 @@
   exportStopped = false;
   exportRevealBtn.style.display = 'none';
   const format = exportFormat.value;
-  const baseName = ((currentVideoFile && currentVideoFile.name) || 'clip').replace(/\.[^.]+$/, '') + ' - Frame Bench';
+  const baseName = ((currentVideoFile && currentVideoFile.name) || 'clip').replace(/\.[^.]+$/, '') + ' - ReelShift';
   const player = document.createElement('video');
   player.muted = true;
   try{
@@ -5103,7 +5135,10 @@
 /* --- Keyboard shortcuts --- */
 const kbBackdrop = document.getElementById('kbBackdrop');
 function toggleShortcuts(open){ kbBackdrop.classList.toggle('open', open === undefined ? !kbBackdrop.classList.contains('open') : open); }
-document.getElementById('shortcutsBtn').addEventListener('click', () => toggleShortcuts(true));
+document.getElementById('shortcutsBtn').addEventListener('click', () => {
+  settingsPage.close();
+  toggleShortcuts(true);
+});
 document.getElementById('kbCloseBtn').addEventListener('click', () => toggleShortcuts(false));
 kbBackdrop.addEventListener('click', e => { if(e.target === kbBackdrop) toggleShortcuts(false); });
 function selectAndShow(i){
@@ -5116,7 +5151,7 @@
 document.addEventListener('keydown', e => {
   const tag = (e.target.tagName || '').toLowerCase();
   if((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === 's'){ e.preventDefault(); if(!saveBtn.disabled) saveProgress(false); return; }
-  if(e.metaKey || e.ctrlKey || e.altKey) return;
+  if(e.metaKey || e.ctrlKey || e.altKey || settingsPage.open) return;
   if(tag === 'input' || tag === 'textarea' || tag === 'select' || e.target.isContentEditable) return;
   if(document.getElementById('cameraSidebar').classList.contains('open')) return;
   if(maskBackdrop.classList.contains('open')){ if(e.key === 'Escape') closeMaskPainter(); return; }
--- main.js
+++ main.js
@@ -4,6 +4,11 @@
 const os = require('os');
 const { pathToFileURL } = require('url');
 const { spawn, spawnSync } = require('child_process');
+
+// Use the existing profile for saved work, recipes and preferences after the rename.
+const userData = path.join(app.getPath('appData'), 'Frame Bench');
+fs.mkdirSync(userData, { recursive: true });
+app.setPath('userData', userData);
 
 function createWindow(){
   const { x, y, width, height } = screen.getDisplayNearestPoint(screen.getCursorScreenPoint()).workArea;
@@ -16,7 +21,7 @@
     height: windowHeight,
     minWidth: Math.min(width, 1000),
     minHeight: Math.min(height, 720),
-    title: 'Frame Bench',
+    title: 'ReelShift',
     backgroundColor: '#0e0c13',
     webPreferences: {
       contextIsolation: true,
@@ -319,10 +324,10 @@
 }
 
 async function exportBegin(event, { suggestedName, format }) {
-  if (!findFfmpeg()) return { ok: false, error: 'The video tool (FFmpeg) is missing from this copy of Frame Bench. Run the Update file again.' };
+  if (!findFfmpeg()) return { ok: false, error: 'The video tool (FFmpeg) is missing from this copy of ReelShift. Run the Update file again.' };
   const isMov = format !== 'mp4';
   const win = BrowserWindow.fromWebContents(event.sender);
-  const filename = (path.basename(suggestedName || '') || 'Frame Bench export') + (isMov ? '.mov' : '.mp4');
+  const filename = (path.basename(suggestedName || '') || 'ReelShift export') + (isMov ? '.mov' : '.mp4');
   let folder = os.homedir();
   try {
     const movies = app.getPath('movies');
@@ -435,7 +440,7 @@
     ${asset('r3', source, sourceStart, total, 'r1', audio)}
     ${asset('r4', destination, patchStart, patchFrames, 'r2', /Stream #.*Audio:/.test(patchProbe.stderr || ''))}
   </resources>
-  <library><event name="FrameBench"><project name="${escape(path.parse(destination).name)}">
+  <library><event name="ReelShift"><project name="${escape(path.parse(destination).name)}">
     <sequence format="r1" duration="${seconds(total)}" tcStart="${seconds(sourceStart)}" tcFormat="${mode}">
       <spine>
         ${entries.join('\n        ')}
--- package.json
+++ package.json
@@ -1,12 +1,12 @@
 {
   "name": "frame-bench",
-  "productName": "Frame Bench",
+  "productName": "ReelShift",
   "version": "1.5.0",
   "description": "A calm, focused workspace for frame-by-frame video editing on Mac",
   "main": "main.js",
   "private": true,
   "scripts": {
-    "package:mac-arm64": "electron-packager . \"Frame Bench\" --platform=darwin --arch=arm64 --out=../release --overwrite --icon=../electron.icns --app-bundle-id=com.electron.frame-bench"
+    "package:mac-arm64": "electron-packager . \"ReelShift\" --platform=darwin --arch=arm64 --out=../release --overwrite --icon=../electron.icns --app-bundle-id=com.electron.frame-bench"
   },
   "devDependencies": {
     "electron": "44.4.3",
REELSHIFT_SETTINGS_PATCH
if /usr/bin/patch -d "$DEST" -p0 -f --dry-run < "$SETTINGS_PATCH" >/dev/null 2>&1; then
  /usr/bin/patch -d "$DEST" -p0 -f < "$SETTINGS_PATCH"
elif ! /usr/bin/patch -d "$DEST" -p0 -f -R --dry-run < "$SETTINGS_PATCH" >/dev/null 2>&1; then
  alert "The ReelShift update could not be applied. Your installed app was kept."
  exit 1
fi
RESIZE_PATCH="$WORK/reelshift-resize.patch"
/bin/cat > "$RESIZE_PATCH" <<'REELSHIFT_RESIZE_PATCH'
--- index.html
+++ index.html
@@ -1447,6 +1447,18 @@
     <form method="dialog">
       <label>Export <select id="exportScope"><option value="edited">Edited range</option><option value="extracted" selected>Extracted range</option><option value="whole">Whole source clip</option></select></label>
       <label>Handles per side <input id="exportHandles" type="number" min="0" max="120" value="0"></label>
+      <label>Output size
+        <select id="exportSize">
+          <option value="">Original size</option>
+          <option value="1920x1080">16:9 Landscape (1920 × 1080)</option>
+          <option value="1080x1920">9:16 Vertical (1080 × 1920)</option>
+          <option value="1080x1080">1:1 Square (1080 × 1080)</option>
+          <option value="1080x1350">4:5 Portrait (1080 × 1350)</option>
+          <option value="1440x1080">4:3 Landscape (1440 × 1080)</option>
+          <option value="1080x1440">3:4 Portrait (1080 × 1440)</option>
+        </select>
+      </label>
+      <output id="exportSizeHint" hidden>Fits the whole frame and fills any unused space with black bars.</output>
       <label><input id="exportUpscale" type="checkbox"> Upscale 2× (Lanczos)</label>
       <label><input id="exportAudio" type="checkbox" checked> Keep original audio if present</label>
       <label><input id="exportTimecode" type="checkbox" checked> Include source timecode if available (MOV)</label>
@@ -5047,6 +5059,7 @@
   player.muted = true;
   try{
     if(!(await chooseExport())) return;
+    const outputSize = byId('exportSize').value;
     const { fps, from, count, sourceFrames, trimHead, trimTail } = exportPlan();
     const extracted = new Map(frames.map(f => [Math.round((f.time - from) * fps), f.canvas]));
     const sourceCanvas = document.createElement('canvas');
@@ -5098,7 +5111,7 @@
     }
     if(exportStopped) throw new Error('stopped');
     showExportProgress('Step 2 of 2 — building the video…', 0.5);
-    const result = await window.exportAPI.finish({ jobId: exportJob, fps, format, audioPath, audioStart: from, keepAudio: exportAudio.checked, includeTimecode, upscale: byId('exportUpscale').checked, conform });
+    const result = await window.exportAPI.finish({ jobId: exportJob, fps, format, audioPath, audioStart: from, keepAudio: exportAudio.checked, includeTimecode, upscale: byId('exportUpscale').checked, outputSize, conform });
     if(!result.ok) throw new Error(result.error);
     const name = result.outPath.split('/').pop();
     showExportProgress(`Saved "${name}" — ${count} frames at ${fps} fps${result.timecode ? ` · timecode ${result.timecode}` : ''}.`, 1, true);
@@ -5448,14 +5461,20 @@
   exportTimecode.disabled = exportFormat.value !== 'mov';
   const conformOption = byId('exportConform');
   const sourcePath = currentVideoFile && window.exportAPI?.pathForFile(currentVideoFile);
-  conformOption.disabled = exportFormat.value !== 'mov' || exportScope.value !== 'edited' || !sourcePath;
-  byId('exportConformHint').textContent = conformOption.disabled
+  const hasPreset = Boolean(byId('exportSize').value);
+  byId('exportSizeHint').hidden = !hasPreset;
+  const upscaleOption = byId('exportUpscale');
+  upscaleOption.disabled = hasPreset;
+  conformOption.disabled = hasPreset || exportFormat.value !== 'mov' || exportScope.value !== 'edited' || !sourcePath;
+  byId('exportConformHint').textContent = hasPreset
+    ? 'Choose Original size to create a Resolve timeline.'
+    : conformOption.disabled
     ? 'Resolve timeline requires ProRes, Edited range, and an original clip linked on disk.'
     : 'Timeline includes the original clip with the edit in place. Handles stay available in the MOV.';
   const { count, fps } = exportPlan();
   byId('exportSummary').textContent = count + ' frames · ' + (count / fps).toFixed(2) + 's · ' +
     (exportFormat.value === 'mp4' ? 'H.264 MP4' : 'ProRes 422 HQ MOV') + ' · ' +
-    (exportAudio.checked ? 'Original audio if present' : 'Silent') + (byId('exportUpscale').checked ? ' · 2× upscale' : '');
+    (exportAudio.checked ? 'Original audio if present' : 'Silent') + (!hasPreset && upscaleOption.checked ? ' · 2× upscale' : '');
 }
 exportOptions.addEventListener('input', refreshExportSummary);
 function chooseExport(){
--- main.js
+++ main.js
@@ -470,7 +470,7 @@
   return (totalMinutes * 60 + seconds) * nominal + frames - drop * (totalMinutes - Math.floor(totalMinutes / 10));
 }
 
-function exportFinish(event, { jobId, fps, format, audioPath, audioStart, keepAudio = true, includeTimecode, upscale, conform }) {
+function exportFinish(event, { jobId, fps, format, audioPath, audioStart, keepAudio = true, includeTimecode, upscale, outputSize, conform }) {
   const job = exportJobs.get(jobId);
   if (!job) return Promise.resolve({ ok: false, error: 'Export was cancelled.' });
   const ffmpeg = findFfmpeg();
@@ -490,13 +490,17 @@
   args.push('-map', '0:v:0');
   if (hasAudio) args.push('-map', '1:a:0?');
   const colour = ['-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-color_range', 'tv'];
+  const preset = ['1920x1080', '1080x1920', '1080x1080', '1080x1350', '1440x1080', '1080x1440']
+    .includes(outputSize) ? outputSize.replace('x', ':') : '';
+  const fit = preset ? preset + ':force_original_aspect_ratio=decrease:force_divisible_by=2:flags=lanczos:' : '';
+  const padding = preset ? ',pad=' + preset + ':(ow-iw)/2:(oh-ih)/2:black,setsar=1' : '';
   const dimensions = upscale ? 'iw*2:ih*2:flags=lanczos:' : '';
   if (isMov) {
-    args.push('-vf', 'scale=' + dimensions + 'out_color_matrix=bt709:out_range=tv,format=yuv422p10le',
+    args.push('-vf', 'scale=' + (fit || dimensions) + 'out_color_matrix=bt709:out_range=tv,format=yuv422p10le' + padding,
       '-c:v', 'prores_ks', '-profile:v', '3', '-vendor', 'apl0', ...colour);
     if (hasAudio) args.push('-c:a', 'pcm_s16le');
   } else {
-    args.push('-vf', 'scale=' + (dimensions || 'trunc(iw/2)*2:trunc(ih/2)*2:') + 'out_color_matrix=bt709:out_range=tv,format=yuv420p',
+    args.push('-vf', 'scale=' + (fit || dimensions || 'trunc(iw/2)*2:trunc(ih/2)*2:') + 'out_color_matrix=bt709:out_range=tv,format=yuv420p' + padding,
       '-c:v', 'libx264', '-preset', 'medium', '-crf', '16', ...colour, '-movflags', '+faststart');
     if (hasAudio) args.push('-c:a', 'aac', '-b:a', '256k');
   }
@@ -521,7 +525,7 @@
       exportJobs.delete(jobId);
       if (code === 0) {
         let xmlPath, xmlError;
-        if (isMov && conform) {
+        if (isMov && conform && !preset) {
           try {
             if (!sourceExists || !conform.source || conform.source !== audioPath) throw new Error('Open the original clip from disk to create a timeline.');
             xmlPath = writeResolveTimeline({
REELSHIFT_RESIZE_PATCH
if /usr/bin/patch -d "$DEST" -p0 -f --dry-run < "$RESIZE_PATCH" >/dev/null 2>&1; then
  /usr/bin/patch -d "$DEST" -p0 -f < "$RESIZE_PATCH"
elif ! /usr/bin/patch -d "$DEST" -p0 -f -R --dry-run < "$RESIZE_PATCH" >/dev/null 2>&1; then
  alert "The resize update could not be applied. Your installed app was kept."
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if ! /usr/bin/python3 - "$DEST/index.html" <<'REELSHIFT_MEDIA_DROP'
from pathlib import Path
import sys

file = Path(sys.argv[1])
html = file.read_text()

source_start = "sourceMedia.addEventListener('dragover',"
source_end = "resetBtn.addEventListener('click',"
result_start = "['dragover','dragenter'].forEach(ev => resultDrop.addEventListener"
result_end = "chooseResultBtn.addEventListener('click',"
for marker in (source_start, source_end, result_start, result_end):
    if html.count(marker) != 1:
        raise SystemExit("ReelShift media drop source changed.")

start = html.index(source_start)
end = html.index(source_end, start)
html = html[:start] + html[end:]

start = html.index(result_start)
end = html.index(result_end, start)
html = html[:start] + """function isResultImageDrop(event, type){
  return type.startsWith('image/') && resultDrop.contains(event.target);
}

window.addEventListener('dragover', event => {
  const transfer = event.dataTransfer;
  if (!transfer?.types.includes('Files')) return;
  event.preventDefault();
  const item = Array.from(transfer.items).find(item => item.kind === 'file');
  const ontoResult = isResultImageDrop(event, item?.type || '');
  sourceMedia.classList.toggle('drag', !ontoResult);
  resultDrop.classList.toggle('drag', ontoResult);
  transfer.dropEffect = 'copy';
});
window.addEventListener('dragleave', event => {
  if (!event.relatedTarget) {
    sourceMedia.classList.remove('drag');
    resultDrop.classList.remove('drag');
  }
});
window.addEventListener('drop', event => {
  const transfer = event.dataTransfer;
  if (!transfer?.types.includes('Files')) return;
  event.preventDefault();
  sourceMedia.classList.remove('drag');
  resultDrop.classList.remove('drag');
  const file = transfer.files[0];
  if (!file) return;
  if (isResultImageDrop(event, file.type)) {
    handlePastedOrDroppedFile(file);
  } else if (!/^(video|image)\\//.test(file.type) &&
             !/\\.(mov|mp4|m4v|webm|mkv|avi|mpg|mpeg|ogv)$/i.test(file.name)) {
    setStatus('Drop a video or image file.');
  } else if (isBusyForSave()) {
    setStatus('Wait for the current operation to finish, then drop the file again.');
  } else {
    openFile(file);
  }
});

""" + html[end:]
file.write_text(html)
REELSHIFT_MEDIA_DROP
then
  alert "The media drop update could not be applied. Your installed app was kept."
  exit 1
fi

if ! python3 "$SCRIPT_DIR/FaceSwap/install.py" "$DEST"; then
  alert "The face swap update could not be applied. Your installed app was kept."
  exit 1
fi

# Reapply the existing Resolve integration to the refreshed staged source.
if [[ -f "$DEST/resolve-media.js" ]]; then
  /bin/rm "$DEST/resolve-media.js"
  if ! python3 "$SCRIPT_DIR/Resolve-ReelShift/patch-app.py" "$DEST"; then
    alert "The Resolve integration could not be reapplied. Your installed app was kept."
    exit 1
  fi
fi

# Keep the export actions and their availability checks behind one toolbar button.
/usr/bin/python3 - "$DEST/index.html" <<'REELSHIFT_EXPORT_MENU'
from pathlib import Path
import sys

file = Path(sys.argv[1])
html = file.read_text()

def replace(old, new):
    global html
    if html.count(old) != 1:
        raise SystemExit(f"ReelShift export layout changed near {old[:70]}")
    html = html.replace(old, new)

gif = '        <button id="buildGifBtn" disabled>Build GIF</button>'
replace(gif + '\n', '')
start = html.index('      <div class="export-tools">')
end = html.index('      </div>', start)
tools = html[start:end]
tools = tools.replace('        <span class="section-kicker">EXPORT</span>', '''        <button id="exportMenuBtn" class="primary" popovertarget="exportMenu">Export <span aria-hidden="true">▾</span></button>
        <div id="exportMenu" popover role="group" aria-label="Export options">
''' + gif)
format_start = tools.index('        <select id="exportFormat"')
format_end = tools.index('</button>', tools.index('id="exportExactBtn"')) + len('</button>')
format_controls = tools[format_start:format_end]
tools = tools[:format_start] + '''        <button id="exportImageBtn" hidden>Export image (.png)…</button>
        <button data-export-format="mov" disabled>ProRes 422 HQ (.mov)</button>
        <button data-export-format="mp4" disabled>H.264 (.mp4)</button>''' + tools[format_end:]
html = html[:start] + tools + '        </div>\n        <div hidden>\n' + format_controls + '\n        </div>\n' + html[end:]

replace('</style>\n</head>', '''  #exportMenuBtn{anchor-name:--export-button;}
  #exportMenu{
    position:fixed;position-anchor:--export-button;
    inset:auto anchor(right) calc(anchor(top) + 6px) auto;
    margin:0;padding:6px;min-width:204px;max-width:calc(100vw - 20px);
    border:1px solid var(--line);border-radius:10px;background:var(--bg);color:var(--text);
    box-shadow:var(--ref-shadow);position-try-fallbacks:flip-block;
  }
  #exportMenu button{display:block;width:100%;text-align:left;margin:0;border-color:transparent;background:transparent;}
  #exportMenu button:not(:disabled):hover,#exportMenu button:focus-visible{background:var(--line);}
  #exportMenu button[hidden]{display:none;}
  #imageExportOptions form{display:grid;gap:12px;}
</style>
</head>''')

replace('  <dialog id="exportOptions"', '''  <dialog id="imageExportOptions" class="feature-dialog" aria-label="Image export settings">
    <form method="dialog">
      <label>Output size <select id="imageExportSize"></select></label>
      <output id="imageExportSizeHint" hidden>Fits the whole image and fills any unused space with black bars.</output>
      <div class="review-actions"><button value="cancel" autofocus>Cancel</button><button value="save" class="primary">Save PNG…</button></div>
    </form>
  </dialog>
  <dialog id="exportOptions"''')

replace("if(!window.exportAPI){ exportExactBtn.style.display = 'none'; exportFormat.style.display = 'none'; }", r"""const exportMenu = document.getElementById('exportMenu');
const exportFormatButtons = exportMenu.querySelectorAll('[data-export-format]');
const exportImageBtn = document.getElementById('exportImageBtn');
const imageExportOptions = document.getElementById('imageExportOptions');
const imageExportSize = document.getElementById('imageExportSize');
const imageExportSizeHint = document.getElementById('imageExportSizeHint');
for(const option of document.getElementById('exportSize').options){
  imageExportSize.append(option.cloneNode(true));
}

exportMenu.addEventListener('beforetoggle', event => {
  if(event.newState === 'open'){
    exportImageBtn.hidden = !currentVideoFile?.type?.startsWith('image/') || !frames[0];
  }
});
imageExportSize.addEventListener('change', () => {
  imageExportSizeHint.hidden = !imageExportSize.value;
});
exportImageBtn.addEventListener('click', () => {
  if(!currentVideoFile?.type?.startsWith('image/') || !frames[0]) return;
  imageExportOptions.returnValue = 'cancel';
  imageExportOptions.showModal();
});
imageExportOptions.addEventListener('close', () => {
  if(imageExportOptions.returnValue !== 'save' || !currentVideoFile?.type?.startsWith('image/')) return;
  const source = frames[0]?.canvas;
  if(!source) return;
  const preset = imageExportSize.value;
  let output = source;
  if(preset){
    const [width, height] = preset.split('x').map(Number);
    const scale = Math.min(width / source.width, height / source.height);
    const fittedWidth = Math.round(source.width * scale);
    const fittedHeight = Math.round(source.height * scale);
    output = document.createElement('canvas');
    output.width = width;
    output.height = height;
    const context = output.getContext('2d');
    context.fillStyle = '#000';
    context.fillRect(0, 0, width, height);
    context.imageSmoothingQuality = 'high';
    context.drawImage(source, Math.floor((width - fittedWidth) / 2),
      Math.floor((height - fittedHeight) / 2), fittedWidth, fittedHeight);
  }
  const name = (currentVideoFile.name || 'image').replace(/\.[^.]+$/, '');
  const filename = name + ' - ReelShift' + (preset ? ' ' + preset : '') + '.png';
  output.toBlob(blob => {
    if(!blob){ setStatus('Could not export the image as PNG.'); return; }
    downloadBlob(blob, filename);
    setStatus('Saved ' + filename);
  }, 'image/png');
});

function refreshExportFormats(){
  for(const button of exportFormatButtons){
    button.hidden = !window.exportAPI;
    button.disabled = exportExactBtn.disabled;
  }
}
new MutationObserver(refreshExportFormats).observe(exportExactBtn, { attributes:true, attributeFilter:['disabled'] });
refreshExportFormats();

exportMenu.addEventListener('click', event => {
  const button = event.target.closest('button');
  if(!button || button.disabled) return;
  exportMenu.hidePopover();
  if(button.dataset.exportFormat){
    exportFormat.value = button.dataset.exportFormat;
    exportFormat.dispatchEvent(new Event('change'));
    exportExactBtn.click();
  }
}, true);""")
file.write_text(html)
REELSHIFT_EXPORT_MENU

REFRAME_PATCH="$WORK/reelshift-reframe.patch"
/bin/cat > "$REFRAME_PATCH" <<'REELSHIFT_REFRAME_PATCH'
--- index.html
+++ index.html
@@ -946,6 +946,14 @@
   #exportMenu button:not(:disabled):hover,#exportMenu button:focus-visible{background:var(--line);}
   #exportMenu button[hidden]{display:none;}
   #imageExportOptions form{display:grid;gap:12px;}
+  .export-reframe{display:grid;gap:6px;}
+  .export-reframe[hidden]{display:none;}
+  .export-reframe canvas{display:block;margin:auto;background:#000;outline-offset:2px;}
+  .export-reframe canvas[data-adjustable]{cursor:grab;touch-action:none;}
+  .export-reframe canvas[data-adjustable]:active{cursor:grabbing;}
+  .export-reframe-actions{display:flex;align-items:center;justify-content:space-between;gap:8px;}
+  .export-reframe input[type=range]{flex:1;}
+  #imageExportOptions,#exportOptions{max-height:calc(100vh - 48px);overflow:auto;}
 </style>
 </head>
 <body>
@@ -1491,7 +1499,17 @@
   <dialog id="imageExportOptions" class="feature-dialog" aria-label="Image export settings">
     <form method="dialog">
       <label>Output size <select id="imageExportSize"></select></label>
-      <output id="imageExportSizeHint" hidden>Fits the whole image and fills any unused space with black bars.</output>
+      <section id="imageReframe" class="export-reframe" aria-label="Framing preview" hidden>
+        <label>Framing <select name="framing">
+          <option value="crop">Fill frame (crop edges)</option>
+          <option value="fit">Fit entire frame (black bars)</option>
+        </select></label>
+        <canvas tabindex="0" aria-label="Output preview" aria-describedby="imageReframeHint"></canvas>
+        <div class="export-reframe-actions">
+          <small id="imageReframeHint">Drag the picture or use the arrow keys.</small>
+          <button type="button" name="center">Center</button>
+        </div>
+      </section>
       <div class="review-actions"><button value="cancel" autofocus>Cancel</button><button value="save" class="primary">Save PNG…</button></div>
     </form>
   </dialog>
@@ -1510,7 +1528,18 @@
           <option value="1080x1440">3:4 Portrait (1080 × 1440)</option>
         </select>
       </label>
-      <output id="exportSizeHint" hidden>Fits the whole frame and fills any unused space with black bars.</output>
+      <section id="videoReframe" class="export-reframe" aria-label="Framing preview" hidden>
+        <label>Framing <select name="framing">
+          <option value="crop">Fill frame (crop edges)</option>
+          <option value="fit">Fit entire frame (black bars)</option>
+        </select></label>
+        <canvas tabindex="0" aria-label="Output preview" aria-describedby="videoReframeHint"></canvas>
+        <div class="export-reframe-actions">
+          <small id="videoReframeHint">Drag the picture or use the arrow keys.</small>
+          <button type="button" name="center">Center</button>
+        </div>
+        <label>Preview frame <input type="range" name="previewFrame" min="1" step="1"></label>
+      </section>
       <label><input id="exportUpscale" type="checkbox"> Upscale 2× (Lanczos)</label>
       <label><input id="exportAudio" type="checkbox" checked> Keep original audio if present</label>
       <label><input id="exportTimecode" type="checkbox" checked> Include source timecode if available (MOV)</label>
@@ -5250,7 +5279,102 @@
 const exportImageBtn = document.getElementById('exportImageBtn');
 const imageExportOptions = document.getElementById('imageExportOptions');
 const imageExportSize = document.getElementById('imageExportSize');
-const imageExportSizeHint = document.getElementById('imageExportSizeHint');
+// Draw the same framing into the preview or the full-resolution export canvas.
+function drawExportFraming(target, source, framing){
+  const { width, height } = target;
+  const context = target.getContext('2d');
+  const crop = framing.mode === 'crop';
+  const scale = (crop ? Math.max : Math.min)(width / source.width, height / source.height);
+  const scaledWidth = source.width * scale;
+  const scaledHeight = source.height * scale;
+  context.fillStyle = '#000';
+  context.fillRect(0, 0, width, height);
+  context.imageSmoothingQuality = 'high';
+  context.drawImage(source, (width - scaledWidth) * (crop ? framing.x : 0.5),
+    (height - scaledHeight) * (crop ? framing.y : 0.5), scaledWidth, scaledHeight);
+}
+
+function createExportFraming(panel, size, sourceAt){
+  const canvas = panel.querySelector('canvas');
+  const mode = panel.querySelector('select');
+  const center = panel.querySelector('button');
+  const hint = panel.querySelector('small');
+  const slider = panel.querySelector('input[type=range]');
+  let x = 0.5, y = 0.5;
+  let drag;
+
+  function current(){
+    return { mode: mode.value, x, y };
+  }
+
+  function refresh(){
+    panel.hidden = !size.value;
+    if(panel.hidden) return;
+    const source = sourceAt(slider ? Number(slider.value) - 1 : 0);
+    if(!source) return;
+    const [width, height] = size.value.split('x').map(Number);
+    // Keep the preview at the exact preset ratio, even at thumbnail size.
+    let divisor = width, remainder = height;
+    while(remainder) [divisor, remainder] = [remainder, divisor % remainder];
+    const scale = Math.floor(Math.min(320 / width, 190 / height) * divisor) / divisor;
+    canvas.width = Math.round(width * scale);
+    canvas.height = Math.round(height * scale);
+    const adjustable = mode.value === 'crop' && width * source.height !== height * source.width;
+    canvas.toggleAttribute('data-adjustable', adjustable);
+    canvas.tabIndex = adjustable ? 0 : -1;
+    center.disabled = !adjustable;
+    hint.textContent = adjustable ? 'Drag the picture or use the arrow keys.'
+      : mode.value === 'fit' ? 'Fits the entire frame.' : 'The source already matches this ratio.';
+    drawExportFraming(canvas, source, current());
+  }
+
+  function reset(){
+    x = y = 0.5;
+    refresh();
+  }
+
+  function movePicture(dx, dy){
+    const source = sourceAt(slider ? Number(slider.value) - 1 : 0);
+    const bounds = canvas.getBoundingClientRect();
+    const scale = Math.max(bounds.width / source.width, bounds.height / source.height);
+    const excessX = source.width * scale - bounds.width;
+    const excessY = source.height * scale - bounds.height;
+    if(excessX > 0.01) x = Math.max(0, Math.min(1, x - dx / excessX));
+    if(excessY > 0.01) y = Math.max(0, Math.min(1, y - dy / excessY));
+    refresh();
+  }
+
+  canvas.addEventListener('pointerdown', event => {
+    if(!canvas.hasAttribute('data-adjustable') || !event.isPrimary || event.button !== 0) return;
+    drag = { id: event.pointerId, x: event.clientX, y: event.clientY };
+    canvas.setPointerCapture(drag.id);
+  });
+  canvas.addEventListener('pointermove', event => {
+    if(drag?.id !== event.pointerId) return;
+    movePicture(event.clientX - drag.x, event.clientY - drag.y);
+    drag.x = event.clientX;
+    drag.y = event.clientY;
+  });
+  canvas.addEventListener('lostpointercapture', () => { drag = undefined; });
+  canvas.addEventListener('keydown', event => {
+    const delta = { ArrowLeft: [-5, 0], ArrowRight: [5, 0], ArrowUp: [0, -5], ArrowDown: [0, 5] }[event.key];
+    if(!delta || !canvas.hasAttribute('data-adjustable')) return;
+    event.preventDefault();
+    movePicture(...delta);
+  });
+  size.addEventListener('change', reset);
+  mode.addEventListener('change', refresh);
+  center.addEventListener('click', reset);
+  slider?.addEventListener('input', refresh);
+  return { current, reset };
+}
+
+const imageFraming = createExportFraming(document.getElementById('imageReframe'),
+  imageExportSize, () => frames[0]?.canvas);
+const videoReframe = document.getElementById('videoReframe');
+const videoPreviewFrame = videoReframe.querySelector('input[type=range]');
+const videoFraming = createExportFraming(videoReframe, document.getElementById('exportSize'),
+  index => frames[index]?.canvas);
 for(const option of document.getElementById('exportSize').options){
   imageExportSize.append(option.cloneNode(true));
 }
@@ -5259,13 +5383,11 @@
   if(event.newState === 'open'){
     exportImageBtn.hidden = !currentVideoFile?.type?.startsWith('image/') || !frames[0];
   }
-});
-imageExportSize.addEventListener('change', () => {
-  imageExportSizeHint.hidden = !imageExportSize.value;
 });
 exportImageBtn.addEventListener('click', () => {
   if(!currentVideoFile?.type?.startsWith('image/') || !frames[0]) return;
   imageExportOptions.returnValue = 'cancel';
+  imageFraming.reset();
   imageExportOptions.showModal();
 });
 imageExportOptions.addEventListener('close', () => {
@@ -5276,18 +5398,10 @@
   let output = source;
   if(preset){
     const [width, height] = preset.split('x').map(Number);
-    const scale = Math.min(width / source.width, height / source.height);
-    const fittedWidth = Math.round(source.width * scale);
-    const fittedHeight = Math.round(source.height * scale);
     output = document.createElement('canvas');
     output.width = width;
     output.height = height;
-    const context = output.getContext('2d');
-    context.fillStyle = '#000';
-    context.fillRect(0, 0, width, height);
-    context.imageSmoothingQuality = 'high';
-    context.drawImage(source, Math.floor((width - fittedWidth) / 2),
-      Math.floor((height - fittedHeight) / 2), fittedWidth, fittedHeight);
+    drawExportFraming(output, source, imageFraming.current());
   }
   const name = (currentVideoFile.name || 'image').replace(/\.[^.]+$/, '');
   const filename = name + ' - ReelShift' + (preset ? ' ' + preset : '') + '.png';
@@ -5381,6 +5495,13 @@
   try{
     if(!returnToResolve && !(await chooseExport())) return;
     const outputSize = returnToResolve ? '' : byId('exportSize').value;
+    const framing = videoFraming.current();
+    const cropCanvas = outputSize && framing.mode === 'crop' ? document.createElement('canvas') : null;
+    if(cropCanvas){
+      const [width, height] = outputSize.split('x').map(Number);
+      cropCanvas.width = width;
+      cropCanvas.height = height;
+    }
     const { fps, from, count, sourceFrames, trimHead, trimTail } = exportPlan();
     const extracted = new Map(frames.map(f => [Math.round((f.time - from) * fps), f.canvas]));
     const sourceCanvas = document.createElement('canvas');
@@ -5408,6 +5529,10 @@
         canvas = sourceCanvas;
       }
       if(!canvas) throw new Error('A frame is missing. Extract the range again before exporting.');
+      if(cropCanvas){
+        drawExportFraming(cropCanvas, canvas, framing);
+        canvas = cropCanvas;
+      }
       const blob = await new Promise(res => canvas.toBlob(res, 'image/png'));
       if(!blob) throw new Error('Could not prepare frame ' + (i + 1) + '.');
       await window.exportAPI.frame(exportJob, i, await blob.arrayBuffer());
@@ -5432,7 +5557,7 @@
     }
     if(exportStopped) throw new Error('stopped');
     showExportProgress('Step 2 of 2 — building the video…', 0.5);
-    const result = await window.exportAPI.finish({ jobId: exportJob, fps, format, audioPath, audioStart: from, keepAudio: exportAudio.checked, includeTimecode, upscale: byId('exportUpscale').checked, outputSize, conform });
+    const result = await window.exportAPI.finish({ jobId: exportJob, fps, format, audioPath, audioStart: from, keepAudio: exportAudio.checked, includeTimecode, upscale: !outputSize && byId('exportUpscale').checked, outputSize: cropCanvas ? '' : outputSize, conform });
     if(!result.ok) throw new Error(result.error);
     if (returnToResolve) {
       const status = await window.resolveMedia.sendResult({ output: result.outPath, source, from, fps, count });
@@ -5793,7 +5918,6 @@
   const conformOption = byId('exportConform');
   const sourcePath = currentVideoFile && sourcePathForFile(currentVideoFile);
   const hasPreset = Boolean(byId('exportSize').value);
-  byId('exportSizeHint').hidden = !hasPreset;
   const upscaleOption = byId('exportUpscale');
   upscaleOption.disabled = hasPreset;
   conformOption.disabled = hasPreset || exportFormat.value !== 'mov' || exportScope.value !== 'edited' || !sourcePath;
@@ -5812,6 +5936,10 @@
   exportScope.options[0].disabled = !frames.some(f => f.replaced);
   if(exportScope.options[0].disabled && exportScope.value === 'edited') exportScope.value = 'extracted';
   refreshExportSummary();
+  videoPreviewFrame.max = frames.length;
+  videoPreviewFrame.value = (selectedIndex ?? 0) + 1;
+  videoPreviewFrame.disabled = frames.length < 2;
+  videoFraming.reset();
   return new Promise(resolve => {
     exportOptions.returnValue = 'cancel';
     exportOptions.addEventListener('close', () => resolve(exportOptions.returnValue === 'save'), { once: true });
REELSHIFT_REFRAME_PATCH
if /usr/bin/patch -d "$DEST" -p0 -f --dry-run < "$REFRAME_PATCH" >/dev/null 2>&1; then
  /usr/bin/patch -d "$DEST" -p0 -f < "$REFRAME_PATCH"
elif ! /usr/bin/patch -d "$DEST" -p0 -f -R --dry-run < "$REFRAME_PATCH" >/dev/null 2>&1; then
  alert "The framing update could not be applied. Your installed app was kept."
  exit 1
fi

if ! /usr/bin/python3 - "$DEST/index.html" <<'REELSHIFT_MEDIA_PREVIEWS'
from pathlib import Path
import sys

path = Path(sys.argv[1])
html = path.read_text()

def replace(old, new):
    global html
    if html.count(old) != 1:
        raise ValueError(f"Expected one match for {old!r}")
    html = html.replace(old, new, 1)

start = html.index('      <div class="clip-preview-wrap">', html.index('id="sourceMedia"'))
end = html.index('      <div class="clip-controls">', start)
html = html[:start] + html[end:]
replace('<div class="clip-bar" id="sourceMedia">', '<div class="clip-bar">')
replace('    <div class="compare-row">', '''    <div class="compare-row" id="mediaPreviews">
      <section class="preview-card clip-bar" id="sourceMedia" aria-labelledby="sourceMediaTitle">
        <div class="preview-heading">
          <div><span class="section-kicker">SOURCE MEDIA</span><h2 id="sourceMediaTitle">Source clip</h2></div>
        </div>
        <div class="big-preview" id="sourceMediaPreview">
          <div class="preview-empty" id="sourceMediaEmpty">Open or drop a video or image.</div>
          <video id="video" controls muted playsinline hidden></video>
          <img id="sourceStill" alt="Original image" hidden>
        </div>
      </section>''')

start = html.index('      <section class="preview-card dt-box" id="dtBox"')
end = html.index('      </section>', start) + len('      </section>\n')
draw_things = html[start:end]
html = html[:start] + html[end:]
anchor = '    <section class="filmstrip-wrap swap-wrap"'
replace(anchor, draw_things.replace('\n  ', '\n')[2:] + '\n' + anchor)

replace('</head>', '''<style>
  #mediaPreviews{
    --media-ratio:1.77777778;
    --preview-height:clamp(200px,34vh,360px);
    grid-template-columns:repeat(3,minmax(0,1fr));
    align-items:start;
    flex:0 0 auto;
  }
  #mediaPreviews .preview-card{min-width:0;}
  #sourceMedia{flex-direction:column;align-items:stretch;gap:0;}
  #mediaPreviews .preview-heading{min-height:34px;}
  #mediaPreviews .big-preview{
    flex:none;
    align-self:center;
    width:min(100%,calc(var(--preview-height) * var(--media-ratio)));
    height:auto;
    aspect-ratio:var(--media-ratio);
  }
  #mediaPreviews .big-preview > *{position:absolute;}
  #sourceMedia #video,#sourceMedia #sourceStill{
    inset:0;width:100%;height:100%;object-fit:contain;border-radius:0;
  }
  #sourceMediaPreview [hidden]{display:none !important;}
  @media(max-width:660px){
    #mediaPreviews{grid-template-columns:minmax(0,1fr);}
  }
</style>
</head>''')

replace("const video = document.getElementById('video');", """const video = document.getElementById('video');
const mediaPreviews = document.getElementById('mediaPreviews');
const sourceMediaTitle = document.getElementById('sourceMediaTitle');
const sourceMediaEmpty = document.getElementById('sourceMediaEmpty');
const sourceStill = document.getElementById('sourceStill');

function resetMediaPreviews(isImage){
  mediaPreviews.style.removeProperty('--media-ratio');
  sourceMediaTitle.textContent = isImage ? 'Source image' : 'Source clip';
  video.hidden = true;
  sourceStill.hidden = true;
  sourceStill.removeAttribute('src');
  sourceMediaEmpty.hidden = false;
}

function sizeMediaPreviews(width, height){
  if(width > 0 && height > 0) mediaPreviews.style.setProperty('--media-ratio', width / height);
}

function showSourceStill(src, width, height){
  sizeMediaPreviews(width, height);
  sourceStill.src = src;
  sourceStill.hidden = false;
  sourceMediaEmpty.hidden = true;
}

function showSourceVideo(){
  if(!video.videoWidth || !video.videoHeight) return;
  sizeMediaPreviews(video.videoWidth, video.videoHeight);
  video.hidden = false;
  sourceMediaEmpty.hidden = true;
}

video.addEventListener('loadedmetadata', showSourceVideo);
video.addEventListener('resize', showSourceVideo);""")
replace("  video.style.visibility = '';\n\n  currentVideoFile = file;", "  resetMediaPreviews(false);\n\n  currentVideoFile = file;")
replace('function loadImageFile(file){\n', 'function loadImageFile(file){\n  resetMediaPreviews(true);\n')
replace("    frames = [{ canvas, originalDataURL: dataURL, replaced: false, method: null, time: 0 }];",
        "    showSourceStill(dataURL, canvas.width, canvas.height);\n    frames = [{ canvas, originalDataURL: dataURL, replaced: false, method: null, time: 0 }];")
replace("""  img.onload = () => {
    const canvas = document.createElement('canvas');
    canvas.width = img.naturalWidth;""", """  img.onload = () => {
    if(currentVideoFile !== file){
      URL.revokeObjectURL(objectURL);
      return;
    }
    const canvas = document.createElement('canvas');
    canvas.width = img.naturalWidth;""")
replace("    setStatus('Could not load that image — try a different file.');",
        "    if(currentVideoFile === file) setStatus('Could not load that image — try a different file.');")
replace("""async function resumeSession(record){
  video.style.visibility = '';
  resumeBanner.style.display = 'none';
  currentVideoFile = record.videoBlob;
  videoURL = URL.createObjectURL(record.videoBlob);
  video.src = videoURL;""", """async function resumeSession(record){
  const isImage = record.videoBlob.type.startsWith('image/');
  resetMediaPreviews(isImage);
  resumeBanner.style.display = 'none';
  currentVideoFile = record.videoBlob;
  videoOnlyControls.style.display = isImage ? 'none' : '';
  if(isImage){
    video.style.display = 'none';
    video.removeAttribute('src');
  }else{
    video.style.display = '';
    videoURL = URL.createObjectURL(record.videoBlob);
    video.src = videoURL;
  }""")
replace("""    const img = await loadImage(fd.dataURL);
    const canvas""", """    const img = await loadImage(fd.dataURL);
    if(i === 0 && isImage){
      showSourceStill(fd.originalDataURL || fd.dataURL, img.width, img.height);
    }
    const canvas""")
start = html.index('async function resumeSession(record)')
end = html.index('\n}', start)
resume = html[start:end]
for button in ('extractBtn', 'exportVideoBtn'):
    resume = resume.replace(f'{button}.disabled = false;', f'{button}.disabled = isImage;')
html = html[:start] + resume + html[end:]
path.write_text(html)
REELSHIFT_MEDIA_PREVIEWS
then
  alert "The media preview layout could not be applied. Your installed app was kept."
  exit 1
fi

if ! python3 - "$DEST/index.html" <<'REELSHIFT_COMPACT_LAYOUT'
from pathlib import Path
import re
import sys

path = Path(sys.argv[1])
html = path.read_text()

def replace(old, new):
    global html
    if html.count(old) != 1:
        raise ValueError(f"Expected one layout match for {old[:100]!r}")
    html = html.replace(old, new, 1)

start = html.index('    <div class="workflow-steps"')
end = html.index('    <div class="clip-bar">', start)
html = html[:start] + html[end:]
html = re.sub(r'^ +\.(?:workflow-step[^ {]*|step-number|step-connector)[^{\n]*\{[^\n]*\}\n', '', html, flags=re.M)
html = re.sub(r'^function setWorkflowStep\(step\)\{\n.*?^\}\n\n', '', html, flags=re.M | re.S)
html = re.sub(r'^ *setWorkflowStep\([123]\);\n', '', html, flags=re.M)

replace('''        <div class="clip-controls-heading">
          <div><span class="section-kicker">CLIP RANGE</span><strong>Choose which frames to work on</strong></div>
          <div class="status" id="status" role="status" aria-live="polite">Open a video or image, or drop it here.</div>
        </div>''', '''        <div class="clip-controls-heading">
          <div><span class="section-kicker">CLIP RANGE</span><strong>Choose which frames to work on</strong></div>
        </div>''')
replace('''            <button id="stopExtractBtn" class="stop-button" disabled>Stop</button>
          </span>
        </div>''', '''            <button id="stopExtractBtn" class="stop-button" disabled>Stop</button>
          </span>
        </div>
        <div class="status" id="status" role="status" aria-live="polite">Open a video or image, or drop it here.</div>''')
replace('  .result-actions #applyResultBtn{grid-column:1/-1;}\n', '')
replace('.result-actions{display:grid;grid-template-columns:1fr 1fr;', '.result-actions{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));')

replace('          <button id="savePngBtn" disabled>Save PNG</button>\n', '')
replace('        <button id="exportImageBtn" hidden>', '        <button id="savePngBtn" disabled hidden>Export selected frame (.png)</button>\n        <button id="exportImageBtn" hidden>')
replace("    exportImageBtn.hidden = !currentVideoFile?.type?.startsWith('image/') || !frames[0];",
        """    const isImage = currentVideoFile?.type?.startsWith('image/');
    exportImageBtn.hidden = !isImage || !frames[0];
    savePngBtn.hidden = Boolean(isImage);""")

batch_start = html.index('    <section class="batch-bar"')
filmstrip_start = html.index('    <section class="filmstrip-wrap"', batch_start)
draw_start = html.index('    <section class="preview-card dt-box"', filmstrip_start)
draw_end = html.index('    <section class="filmstrip-wrap swap-wrap"', draw_start)
batch = html[batch_start:filmstrip_start]
filmstrip = html[filmstrip_start:draw_start]
draw = html[draw_start:draw_end]
panels = ''.join('  ' + line if line.strip() else line for line in (batch + draw).rstrip().splitlines(keepends=True))
html = (html[:batch_start] + filmstrip + '    <div class="editing-panels">\n' +
        panels + '\n    </div>\n\n' + html[draw_end:])

css = """
  .clip-controls{flex-direction:row;align-items:center;justify-content:flex-start;flex-wrap:wrap;}
  .clip-controls-heading{flex:0 0 auto;}
  .clip-controls > .status{flex:1 1 160px;margin:0;min-height:0;text-align:right;
    font-size:10px;overflow-wrap:anywhere;}
  .result-actions button{overflow-wrap:anywhere;}
  .editing-panels{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:6px;align-items:start;}
  .editing-panels > *{min-width:0;}
  .editing-panels .batch-status{flex:1 0 100%;text-align:left;}
  @media(max-width:900px){
    .editing-panels{grid-template-columns:minmax(0,1fr);}
  }
  @media(max-width:700px){
    .clip-controls > .status{text-align:left;}
  }
"""
html = html.replace('</style>', css + '</style>', 1)
path.write_text(html)
REELSHIFT_COMPACT_LAYOUT
then
  alert "The editing layout could not be applied. Your installed app was kept."
  exit 1
fi

if ! python3 "$SCRIPT_DIR/reelshift-stability.py" "$DEST"; then
  alert "The media stability update could not be applied. Your installed app was kept."
  exit 1
fi

if ! python3 "$SCRIPT_DIR/reelshift-prompt-workspace.py" "$DEST"; then
  alert "The prompt workspace update could not be applied. Your installed app was kept."
  exit 1
fi

if ! python3 "$SCRIPT_DIR/reelshift-h3-director.py" "$DEST"; then
  alert "The H3 Director update could not be applied. Your installed app was kept."
  exit 1
fi

if ! python3 "$SCRIPT_DIR/reelshift-workspace-layout.py" "$DEST"; then
  alert "The workspace organization update could not be applied. Your installed app was kept."
  exit 1
fi

# Electron uses CFBundleName to locate the existing helper executables.
/usr/libexec/PlistBuddy -c "Set :CFBundleDisplayName ReelShift" "$NEW_APP/Contents/Info.plist"
/usr/bin/xattr -cr "$NEW_APP" 2>/dev/null || true
if [[ -f "$DEST/bin/ffmpeg" ]]; then /bin/chmod +x "$DEST/bin/ffmpeg"; /usr/bin/codesign --force --sign - "$DEST/bin/ffmpeg" >/dev/null 2>&1 || true; fi
/usr/bin/codesign --force --deep --sign - "$NEW_APP" >/dev/null 2>&1 || true

if [[ "${1:-}" == --stage-only ]]; then
  /usr/bin/codesign --verify --deep --strict "$NEW_APP"
  echo "ReelShift staged and signature verified."
  exit 0
fi

# 4. Swap it into place (asks for your Mac password), keeping a backup
if /usr/bin/osascript - "$NEW_APP" "$TARGET_APP" "$BACKUP_APP" "$INSTALL_APP" <<'APPLESCRIPT'
on run argv
  set sourceApp to quoted form of (item 1 of argv)
  set currentApp to quoted form of (item 2 of argv)
  set backupApp to quoted form of (item 3 of argv)
  set installApp to quoted form of (item 4 of argv)
  set installCommand to "set -eu
source_app=$1
current_app=$2
backup_app=$3
install_app=$4
if [ \"$current_app\" != \"$install_app\" ] && [ -e \"$install_app\" ]; then exit 1; fi
if [ -e \"$backup_app\" ]; then exit 1; fi
stage=$(/usr/bin/mktemp -d \"$(/usr/bin/dirname \"$install_app\")/.reelshift.XXXXXX\")
trap '/bin/rm -rf \"$stage\"' EXIT
/usr/bin/ditto \"$source_app\" \"$stage/ReelShift.app\"
if [ -d \"$current_app\" ]; then /bin/mv \"$current_app\" \"$backup_app\"; fi
if ! /bin/mv -n \"$stage/ReelShift.app\" \"$install_app\" || [ -d \"$stage/ReelShift.app\" ]; then
  if [ -d \"$backup_app\" ] && [ ! -e \"$current_app\" ]; then /bin/mv \"$backup_app\" \"$current_app\"; fi
  exit 1
fi"
  do shell script ("/bin/bash -c " & quoted form of installCommand & " -- " & sourceApp & " " & currentApp & " " & backupApp & " " & installApp) with administrator privileges
end run
APPLESCRIPT
then
  if /usr/bin/osascript -e 'display dialog "ReelShift is ready." buttons {"OK", "Open ReelShift"} default button "Open ReelShift" with title "Installation complete"' | grep -q "Open ReelShift"; then
    /usr/bin/open "$INSTALL_APP"
  fi
else
  alert "The update did not finish."
  exit 1
fi
