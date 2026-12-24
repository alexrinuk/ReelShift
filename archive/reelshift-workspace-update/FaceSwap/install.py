"""Apply the face swap workflow to the staged ReelShift source."""
from pathlib import Path
import shutil
import sys

app = Path(sys.argv[1])
base = Path(__file__).resolve().parent

def replace(text, old, new):
    if text.count(old) != 1:
        raise SystemExit(f"ReelShift source layout changed near {old[:75]}")
    return text.replace(old, new)

def replace_section(text, start, end, replacement):
    start_at = text.index(start)
    end_at = text.index(end, start_at)
    return text[:start_at] + replacement + text[end_at:]

html = app / "index.html"
main = app / "main.js"
preload = app / "preload.js"
source = html.read_text()
if 'id="faceBatchPreview"' in source:
    sys.exit(0)

source = replace(source, '<div id="faceSelectBackdrop">', '''<style>
  #faceBatchPreview{width:min(820px,90vw);max-height:85vh;overflow:auto;}
  .face-preview-row{display:grid;grid-template-columns:1fr 1fr;gap:8px;margin-block:12px;}
  .face-preview-row strong{grid-column:1/-1;}
  .face-preview-row figure{margin:0;}
  .face-preview-row img{display:block;max-width:100%;max-height:180px;object-fit:contain;}
  .face-swap-settings{display:flex;flex-wrap:wrap;gap:10px;margin-block:6px;}
</style>
<dialog id="faceBatchPreview" class="feature-dialog" aria-labelledby="faceBatchPreviewTitle">
  <form method="dialog">
    <h2 id="faceBatchPreviewTitle">Preview face swap</h2>
    <div id="faceBatchPreviewFrames"></div>
    <div class="review-actions">
      <button value="cancel">Cancel</button>
      <button id="faceBatchApply" class="primary" value="apply">Apply to range</button>
    </div>
  </form>
</dialog>
<div id="faceSelectBackdrop">''')
source = replace(source, '<h2>Multiple faces found</h2>', '<h2 id="faceSelectTitle">Multiple faces found</h2>')
source = replace(source, '<p>Click the face you want to replace.</p>', '<p id="faceSelectDescription">Click the face you want to replace.</p>')
source = replace(source, '          <input type="file" id="faceSwapInput"', '''          <details>
            <summary>Face swap settings</summary>
            <div class="face-swap-settings">
              <label>Blend strength <input id="faceBlendStrength" type="range" min="0" max="100" value="100"></label>
              <label>Edge softness <input id="faceEdgeSoftness" type="range" min="0" max="100" value="45"></label>
            </div>
          </details>
          <input type="file" id="faceSwapInput"''')
source = replace(source, "function pickFaceFromList(faces){", """function pickFaceFromList(faces, title = 'Multiple faces found', description = 'Click the face you want to replace.'){
  document.getElementById('faceSelectTitle').textContent = title;
  document.getElementById('faceSelectDescription').textContent = description;""")
source = replace(source, "runFaceSwap(cachedFaceSource.dataURL);", "runFaceSwap(cachedFaceSource);")
source = replace(source, "runFaceSwap(sourceDataURL);", "runFaceSwap(cachedFaceSource);")
source = replace_section(source, "async function runFaceSwap(", "revertBtn.addEventListener", "")
source = replace(source, "function showResultImage(url){", "function showResultImage(url){\n  pendingFaceFrame = null;")
source = replace(source, "function clearResult(){", "function clearResult(){\n  pendingFaceFrame = null;")
source = replace_section(source, "applyResultBtn.addEventListener('click', () => {", "clearResultBtn.addEventListener", """applyResultBtn.addEventListener('click', () => {
  const url = pendingResultURL;
  const bound = pendingFaceFrame;
  const index = bound?.index ?? selectedIndex;
  const frame = frames[index];
  if(!url || !frame || batchRunning) return;
  const img = new Image();
  img.onload = () => {
    if(url !== pendingResultURL || batchRunning) return;
    if(frames[index] !== frame || (bound && (bound.frame !== frame || bound.image !== frame.canvas.toDataURL('image/png')))){
      clearResult();
      setStatus('The target frame changed. Generate a new result.');
      return;
    }
    applyImageToFrame(img, index, bound ? 'faceswap' : 'pasted');
    setStatus('Result applied to frame F' + String(index).padStart(4, '0') + '.');
    clearResult();
  };
  img.onerror = () => setStatus('Could not load the result image.');
  img.src = url;
});

""")
source = replace(source, "  if(document.getElementById('faceSelectBackdrop').classList.contains('open')) return;", """  if(faceSelectBackdrop.classList.contains('open')){
    if(e.key === 'Escape') faceSelectCancelBtn.click();
    return;
  }
  if(facePreview.open) return;""")
source = replace(source, "faceSwapBtn.disabled = selectedIndex === null;", "faceSwapBtn.disabled = selectedIndex === null || faceSwapBusy || batchRunning;")
source = replace(source, "function bboxCenter(b){ return [(b[0] + b[2]) / 2, (b[1] + b[3]) / 2]; }\n", "")
source = replace(source, "batchFaceSwapBtn.disabled = !r || batchRunning;", "batchFaceSwapBtn.disabled = !r || batchRunning || faceSwapBusy;")
source = replace(source, "if(cachedFaceSource) runBatchFaceSwap();", "if(faceSwapBusy || batchRunning) return;\n  if(cachedFaceSource) runBatchFaceSwap();")
source = replace(source, "const hasResult = !!(resultImg", "const hasResult = !pendingFaceFrame && !!(resultImg")
source = replace(source, "if(!r || batchRunning || !resultImg.src) return;", "if(!r || batchRunning || pendingFaceFrame || !resultImg.src) return;")
source = replace_section(source, "async function runBatchFaceSwap(){", "batchApplyResultBtn.addEventListener", (base / "face-swap-ui.js").read_text() + "\n")
source = replace(source, "batchCancelled = true; setBatchStatus('Stopping after this frame…'", "batchCancelled = true;\n  if(faceSelectBackdrop.classList.contains('open')) faceSelectCancelBtn.click();\n  setBatchStatus('Stopping after this frame…'")
# These are read by edit-button updates during initial setup.
for declaration in ("let faceSwapBusy = false;\n", "let pendingFaceFrame = null;\n"):
    source = replace(source, declaration, "")
    source = replace(source, "let pendingResultURL = null;", declaration + "let pendingResultURL = null;")

main_text = replace_section(main.read_text(), "// --- Face swap:", "function registerFaceSwapHandler()", "")
main_text = replace_section(main_text, "function registerFaceSwapHandler()", "\n}\n", "function registerFaceSwapHandler() {\n  require('./face-swap-service')(ipcMain);")
preload_text = replace_section(preload.read_text(), "contextBridge.exposeInMainWorld('faceSwapAPI',", "contextBridge.exposeInMainWorld('localAssetsAPI',", """contextBridge.exposeInMainWorld('faceSwapAPI', {
  session: (command, payload) => ipcRenderer.invoke('face-swap:session', command, payload)
});

""")
html.write_text(source)
main.write_text(main_text)
preload.write_text(preload_text)
shutil.copy2(base / "face-swap-service.js", app)
shutil.copy2(base / "face_swap_session.py", app / "python")
