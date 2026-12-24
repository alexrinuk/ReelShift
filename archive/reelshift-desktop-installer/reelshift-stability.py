"""Apply the media memory safeguards to the staged Electron app."""
import sys
from pathlib import Path

app = Path(sys.argv[1])
html = app / "index.html"
main = app / "main.js"


def replace(source, old, new):
    if source.count(old) != 1:
        raise SystemExit(f"Expected one occurrence of {old[:100]!r}")
    return source.replace(old, new)


source = html.read_text()
source = replace(source, "function openFile(file){", """// Keep the estimated working set for both extracted clips within one budget.
const frameMemoryBudget = 768 * 1024 * 1024;
let stillSourceURL = '';
let resumeIncomplete = false;
function extractionLimit(width, height, otherFrames){
  const used = otherFrames.reduce((bytes, frame) =>
    bytes + frame.canvas.width * frame.canvas.height * 16, 0);
  return Math.max(0, Math.floor((frameMemoryBudget - used) / (width * height * 16)));
}
function extractionLimitMessage(total, limit, fps){
  const seconds = Math.floor(100 * limit / fps) / 100;
  return limit
    ? `This range needs ${total} frames. At this resolution, extract up to ${limit} frames (about ${seconds}s at ${fps} fps). Shorten the range or lower the frame rate.`
    : 'The loaded frames leave too little memory for this resolution. Clear the other clip’s frames first.';
}
function scaledFramePreview(canvas, maxEdge){
  const scale = Math.min(1, maxEdge / Math.max(canvas.width, canvas.height));
  const preview = document.createElement('canvas');
  preview.width = Math.max(1, Math.round(canvas.width * scale));
  preview.height = Math.max(1, Math.round(canvas.height * scale));
  preview.getContext('2d').drawImage(canvas, 0, 0, preview.width, preview.height);
  return preview.toDataURL('image/png');
}

function openFile(file){""")
source = replace(source, "  if(!file || (window.frameBenchShotReady && shotBusy)", "  if(!file || !stopExtractBtn.disabled || !swapStopBtn.disabled || (window.frameBenchShotReady && shotBusy)")
source = replace(source, "  if(file.type && file.type.startsWith('image/')){", "  resumeIncomplete = false;\n  if(file.type && file.type.startsWith('image/')){")
source = replace(source, "function loadSwapClip(file){\n  if(!file) return;", "function loadSwapClip(file){\n  if(!file || !swapStopBtn.disabled || !stopExtractBtn.disabled) return;")
source = replace(source, "  if(!video.duration || !isFinite(video.duration)){", "  if(!swapStopBtn.disabled) return;\n  if(!video.duration || !isFinite(video.duration)){")
source = replace(source, "  const dur = swapVideo.duration;", "  if(!stopExtractBtn.disabled) return;\n  const dur = swapVideo.duration;")
source = replace(source, "  if(!frames.length || !currentVideoFile) return false;", "  if(resumeIncomplete || !frames.length || !currentVideoFile) return false;")
source = replace(source, "  window.frameBenchMetaDirty = false;\n    lastSavedAt", "  window.frameBenchMetaDirty = false;\n    resumeIncomplete = false;\n    lastSavedAt")
source = replace(source, "function resetMediaPreviews(isImage){", """function resetMediaPreviews(isImage){
  if(stillSourceURL) URL.revokeObjectURL(stillSourceURL);
  stillSourceURL = '';
  if(videoURL) URL.revokeObjectURL(videoURL);
  videoURL = '';""")
source = replace(source, "  const objectURL = URL.createObjectURL(file);", "  const objectURL = stillSourceURL = URL.createObjectURL(file);")
source = replace(source, """    const canvas = document.createElement('canvas');
    canvas.width = img.naturalWidth;""", """    if(img.naturalWidth * img.naturalHeight > 48_000_000 ||
       Math.max(img.naturalWidth, img.naturalHeight) > 16384 ||
       extractionLimit(img.naturalWidth, img.naturalHeight, swapFrames) < 1){
      URL.revokeObjectURL(objectURL);
      stillSourceURL = '';
      setStatus('This image is too large for the available editing memory. Try a smaller image or clear the second clip’s frames.');
      return;
    }
    const canvas = document.createElement('canvas');
    canvas.width = img.naturalWidth;""")
source = replace(source, """    const dataURL = canvas.toDataURL('image/png');

    showSourceStill(dataURL, canvas.width, canvas.height);
    frames = [{ canvas, originalDataURL: dataURL, replaced: false, method: null, time: 0 }];
    addThumb(0, dataURL);""", """    showSourceStill(scaledFramePreview(canvas, 1600), canvas.width, canvas.height);
    frames = [{ canvas, originalDataURL: objectURL, replaced: false, method: null, time: 0 }];
    addThumb(0);""")
source = replace(source, """    setStatus('Image loaded — ready to edit.');
    URL.revokeObjectURL(objectURL);""", """    setStatus('Image loaded — ready to edit.');""")
source = replace(source, """  const rangeEnd = (rawEnd > rangeStart) ? Math.min(rawEnd, video.duration) : video.duration;
  const total = Math.max(1, Math.floor((rangeEnd - rangeStart) * fps));
  frames = [];""", """  let rangeEnd = (rawEnd > rangeStart) ? Math.min(rawEnd, video.duration) : video.duration;
  let total = Math.max(1, Math.floor((rangeEnd - rangeStart) * fps + 1e-8));
  const limit = extractionLimit(video.videoWidth, video.videoHeight, swapFrames);
  if(total > limit){
    setStatus(extractionLimitMessage(total, limit, fps));
    if(!limit || !window.confirm(
      `This range needs ${total} frames. Extract the first ${limit} frames of the selected range ` +
      `at the original resolution and ${fps} fps (about ${Number((limit / fps).toFixed(3))} seconds)?`
    )) return;
    total = limit;
    rangeEnd = rangeStart + total / fps;
    rangeEndInput.value = String(rangeEnd);
  }
  resumeIncomplete = false;
  frames = [];
  selectedIndex = null;
  updateSelectedPanel();""")
source = replace(source, "${frames.length} frames extracted at ${fps} fps.",
                 "${frames.length} frames extracted at ${fps} fps (${w} × ${h}).")
source = replace(source, "      selectedIndex,\n      swap: sw ? {",
                 """      selectedIndex,
      frameSize: { width: frames[0].canvas.width, height: frames[0].canvas.height },
      swap: sw ? {""")
source = replace(source, """  const total = Math.max(1, Math.floor((end - start) * fps));
  swapFrames = [];""", """  const total = Math.max(1, Math.floor((end - start) * fps));
  const limit = extractionLimit(swapVideo.videoWidth, swapVideo.videoHeight, frames);
  if(total > limit){ setSwapStatus(extractionLimitMessage(total, limit, fps)); return; }
  swapFrames = [];""")
source = replace(source, """async function extractAtTimes(times){
  frames = [];""", """async function extractAtTimes(times, frameSize){
  const { width: w, height: h } = frameSize || { width: video.videoWidth, height: video.videoHeight };
  const limit = extractionLimit(w, h, swapFrames);
  if(times.length > limit) throw new Error(extractionLimitMessage(times.length, limit, Number(fpsInput.value)));
  frames = [];""")
source = replace(source, """  const w = video.videoWidth, h = video.videoHeight;
  for(let i = 0; i < times.length; i++){""", """  for(let i = 0; i < times.length; i++){""")
source = replace(source, "await extractAtTimes(meta.times || []);",
                 "await extractAtTimes(meta.times || [], meta.frameSize);")
source = replace(source, """          swapExtractBtn.click();""", """          const fps = Math.max(1, Math.min(120, Number(fpsInput.value) || 30));
          const duration = swapVideo.duration;
          const start = Math.max(0, Math.min(Number(swapFromSec.value) || 0, duration));
          const end = Number(swapToSec.value) || 0;
          const count = Math.max(1, Math.floor(((end > start ? Math.min(end, duration) : duration) - start) * fps));
          const limit = extractionLimit(swapVideo.videoWidth, swapVideo.videoHeight, frames);
          if(count > limit){
            resumeIncomplete = true;
            throw new Error('Second clip: ' + extractionLimitMessage(count, limit, fps));
          }
          swapExtractBtn.click();""")
source = replace(source, "function addThumb(i, dataURL){", "function addThumb(i){")
source = replace(source, """function addThumb(i){
  const div = document.createElement('div');
  div.className = 'frame-thumb';
  div.dataset.index = i;
  const img = document.createElement('img');
  img.src = dataURL;
  const idx =""", """function addThumb(i){
  const div = document.createElement('div');
  div.className = 'frame-thumb';
  div.dataset.index = i;
  const img = document.createElement('img');
  img.width = 160;
  img.loading = 'lazy';
  img.src = scaledFramePreview(frames[i].canvas, 160);
  const idx =""")
for old in ("addThumb(i, dataURL);", "addThumb(i, fd.dataURL);"):
    if old not in source:
        raise SystemExit(f"Missing thumbnail call: {old}")
    source = source.replace(old, "addThumb(i);")
for old in (
    "f.canvas.toDataURL('image/png');",
    "f.canvas.toDataURL('image/jpeg', 0.75);",
    "f.originalDataURL;",
    "f.replaced ? f.canvas.toDataURL('image/jpeg', 0.75) : f.originalDataURL;",
):
    source = replace(source, "thumb.querySelector('img').src = " + old,
                     "thumb.querySelector('img').src = scaledFramePreview(f.canvas, 160);")
source = replace(source, "  previewCurrent.src = f.canvas.toDataURL('image/png');",
                 "  previewCurrent.src = scaledFramePreview(f.canvas, 1600);")
html.write_text(source)

source = main.read_text()
source = replace(source, "  attachResolveMedia(win);", """  win.webContents.on('render-process-gone', async (_event, details) => {
    if(details.reason === 'clean-exit' || win.isDestroyed()) return;
    console.error('ReelShift renderer exited:', details);
    const choice = await dialog.showMessageBox(win, {
      type: 'error',
      title: 'ReelShift',
      message: 'The editing window closed unexpectedly.',
      detail: 'Reopen ReelShift to resume your last saved session. Changes made after the last save may be lost.',
      buttons: ['Reopen ReelShift', 'Close Window'],
      defaultId: 0,
      cancelId: 1
    });
    if(win.isDestroyed()) return;
    if(choice.response === 0) win.reload();
    else win.close();
  });
  attachResolveMedia(win);""")
main.write_text(source)
