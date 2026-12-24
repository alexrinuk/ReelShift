import shutil
import sys
from pathlib import Path

app = Path(sys.argv[1])
base = Path(__file__).resolve().parent

def replace(file, old, new):
    text = file.read_text()
    if text.count(old) != 1:
        raise SystemExit(f"ReelShift source layout changed in {file.name}")
    file.write_text(text.replace(old, new))

def install_source_handoff():
    main = app / "main.js"
    replace(main, "function createWindow(){", "const attachResolveMedia = require('./resolve-media');\n\nfunction createWindow(){")
    replace(main, "  win.loadFile(", "  attachResolveMedia(win);\n  win.loadFile(")
    with (app / "preload.js").open("a") as file:
        file.write("""
contextBridge.exposeInMainWorld('resolveMedia', {
  onOpen: callback => ipcRenderer.on('resolve-media:open', (_, filePath) => callback(filePath)),
  read: offset => ipcRenderer.invoke('resolve-media:read', offset),
  done: () => ipcRenderer.send('resolve-media:done')
});
""")
    html = app / "index.html"
    replace(html, "let currentVideoFile = null;", """let currentVideoFile = null;
const resolveSourcePaths = new WeakMap();
function sourcePathForFile(file) {
  return resolveSourcePaths.get(file) || window.exportAPI?.pathForFile(file);
}

window.resolveMedia.onOpen(async filePath => {
  const name = filePath.split('/').pop();
  try {
    const chunks = [];
    const chunkSize = 8 * 1024 * 1024;
    const types = { mov: 'video/quicktime', mp4: 'video/mp4', m4v: 'video/mp4',
      webm: 'video/webm', png: 'image/png', jpg: 'image/jpeg', jpeg: 'image/jpeg' };
    const type = types[name.split('.').pop().toLowerCase()] || 'video/unknown';
    setStatus('Reading ' + name + '…', true);
    for (let offset = 0;; offset += chunkSize) {
      const chunk = await window.resolveMedia.read(offset);
      if (chunk.length) chunks.push(chunk);
      if (chunk.length < chunkSize) break;
    }
    if (!chunks.length) throw new Error('The source file is empty.');
    if ((window.frameBenchShotReady && shotBusy) || exportJob || batchRunning) {
      throw new Error('ReelShift is busy. Send the source again when it finishes.');
    }
    const file = new File(chunks, name, { type });
    resolveSourcePaths.set(file, filePath);
    openFile(file);
  } catch (error) {
    setStatus(error.message);
  } finally {
    window.resolveMedia.done();
  }
});""")
    text = html.read_text()
    for expression in ("window.exportAPI.pathForFile(currentVideoFile)", "window.exportAPI?.pathForFile(currentVideoFile)"):
        if text.count(expression) != 1:
            raise SystemExit("ReelShift export source lookup changed.")
        text = text.replace(expression, "sourcePathForFile(currentVideoFile)")
    html.write_text(text)

if not (app / "resolve-media.js").is_file():
    install_source_handoff()

shutil.copy2(base / "resolve-media.js", app)
shutil.copy2(base / "return-bridge.js", app)

main = app / "main.js"
preload = app / "preload.js"
html = app / "index.html"
if "id=\"sendToResolveBtn\"" not in html.read_text():
    replace(main, 'async function exportBegin(event, { suggestedName, format }) {',
            '''const { reserveOutput, sendResult } = require('./return-bridge');

async function exportBegin(event, { suggestedName, format, returnToResolve }) {''')
    replace(main, '  const choice = await dialog.showSaveDialog(win, {', '''  if (returnToResolve) {
    const outPath = await reserveOutput(isMov ? 'mov' : 'mp4');
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'frame-bench-export-'));
    const jobId = path.basename(dir);
    exportJobs.set(jobId, { dir, count: 0, proc: null, outPath });
    return { ok: true, jobId, outPath };
  }
  const choice = await dialog.showSaveDialog(win, {''')
    replace(main, """  ipcMain.handle('export:begin', exportBegin);""", """  ipcMain.handle('export:begin', exportBegin);
  ipcMain.handle('resolve-media:return', async (event, payload) => {
    if (payload.png) {
      payload.output = await reserveOutput('png');
      await fs.promises.writeFile(payload.output, Buffer.from(payload.png));
      delete payload.png;
    }
    return sendResult(payload);
  });""")
    replace(preload, "  done: () => ipcRenderer.send('resolve-media:done')",
            """  done: () => ipcRenderer.send('resolve-media:done'),
  sendResult: payload => ipcRenderer.invoke('resolve-media:return', payload)""")
    replace(html, 'Export video <span aria-hidden="true">→</span></button>',
            'Export video <span aria-hidden="true">→</span></button>\n'
            '        <button id="sendToResolveBtn" disabled>Send to Resolve</button>')
    replace(html, "exportExactBtn.addEventListener('click', async () => {", """const sendToResolveBtn = document.getElementById('sendToResolveBtn');
let resolveReturnInProgress = false;
function refreshResolveReturnButton(){
  sendToResolveBtn.disabled = !frames.length || resolveReturnInProgress ||
    (currentVideoFile?.type?.startsWith('image/') ? !stopExtractBtn.disabled : exportExactBtn.disabled);
}
new MutationObserver(refreshResolveReturnButton).observe(exportExactBtn, { attributes: true, attributeFilter: ['disabled'] });
new MutationObserver(refreshResolveReturnButton).observe(stopExtractBtn, { attributes: true, attributeFilter: ['disabled'] });
new MutationObserver(refreshResolveReturnButton).observe(exportFramesBtn, { attributes: true, attributeFilter: ['disabled'] });

sendToResolveBtn.addEventListener('click', async () => {
  if (!frames.length || resolveReturnInProgress || exportJob || batchRunning || !stopExtractBtn.disabled) return;
  resolveReturnInProgress = true;
  refreshResolveReturnButton();
  try {
    if (currentVideoFile?.type?.startsWith('image/')) {
      const source = sourcePathForFile(currentVideoFile);
      const blob = await new Promise(resolve => frames[0].canvas.toBlob(resolve, 'image/png'));
      if (!blob) throw new Error('Could not prepare the edited frame.');
      setStatus(await window.resolveMedia.sendResult({ source, png: await blob.arrayBuffer() }));
    } else {
      await exportEditedVideo(true);
    }
  } catch (error) {
    setStatus('Could not send to Resolve. ' + error.message);
  } finally {
    resolveReturnInProgress = false;
    refreshResolveReturnButton();
  }
});

exportExactBtn.addEventListener('click', () => {
  if (!resolveReturnInProgress) void exportEditedVideo(false);
});

async function exportEditedVideo(returnToResolve) {""")
    replace(html, "    if(!(await chooseExport())) return;", "    if(!returnToResolve && !(await chooseExport())) return;")
    replace(html, "{ suggestedName: baseName, format }", "{ suggestedName: baseName, format, returnToResolve }")
    replace(html, "const wantsConform = !byId('exportConform').disabled", "const wantsConform = !returnToResolve && !byId('exportConform').disabled")
    replace(html, "    const name = result.outPath.split('/').pop();", """    if (returnToResolve) {
      const status = await window.resolveMedia.sendResult({ output: result.outPath, source, from, fps, count });
      showExportProgress(status, 1, true);
      setStatus(status);
      return;
    }
    const name = result.outPath.split('/').pop();""")
    replace(html, " : 'Export failed: ' + err.message;", " : (returnToResolve ? 'Could not send to Resolve. ' : 'Export failed: ') + err.message;")
    replace(html, "});\nexportCancelBtn.addEventListener('click'", "}\nexportCancelBtn.addEventListener('click'")

if "const outputSize = byId('exportSize').value;" in html.read_text():
    replace(html, "const outputSize = byId('exportSize').value;",
            "const outputSize = returnToResolve ? '' : byId('exportSize').value;")
