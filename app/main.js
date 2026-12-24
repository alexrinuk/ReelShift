const { app, BrowserWindow, Menu, ipcMain, dialog, shell, screen } = require('electron');
const path = require('path');
const fs = require('fs');
const os = require('os');
const { pathToFileURL } = require('url');
const { spawn, spawnSync } = require('child_process');

// Use the existing profile for saved work, recipes and preferences after the rename.
const userData = path.join(app.getPath('appData'), 'Frame Bench');
fs.mkdirSync(userData, { recursive: true });
app.setPath('userData', userData);

const attachResolveMedia = require('./resolve-media');

function createWindow(){
  const { x, y, width, height } = screen.getDisplayNearestPoint(screen.getCursorScreenPoint()).workArea;
  const windowWidth = width;
  const windowHeight = height;
  const win = new BrowserWindow({
    x: x + Math.floor((width - windowWidth) / 2),
    y: y + Math.floor((height - windowHeight) / 2),
    width: windowWidth,
    height: windowHeight,
    minWidth: Math.min(width, 1000),
    minHeight: Math.min(height, 720),
    title: 'ReelShift',
    backgroundColor: '#0e0c13',
    webPreferences: {
      contextIsolation: true,
      nodeIntegration: false,
      spellcheck: false,
      preload: path.join(__dirname, 'preload.js')
    }
  });

  win.webContents.on('render-process-gone', async (_event, details) => {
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
  attachResolveMedia(win);
  win.loadFile(path.join(__dirname, 'index.html'));
}

// Minimal menu bar — mainly so Cmd+C / Cmd+V / Cmd+Q behave like a normal Mac app.
function buildMenu(){
  const template = [
    {
      label: app.name,
      submenu: [
        { role: 'about' },
        { type: 'separator' },
        { role: 'quit' }
      ]
    },
    {
      label: 'Edit',
      submenu: [
        { role: 'undo' },
        { role: 'redo' },
        { type: 'separator' },
        { role: 'cut' },
        { role: 'copy' },
        { role: 'paste' },
        { role: 'selectAll' }
      ]
    },
    {
      label: 'Window',
      submenu: [
        { role: 'minimize' },
        { role: 'close' }
      ]
    }
  ];
  Menu.setApplicationMenu(Menu.buildFromTemplate(template));
}

// --- Saved prompts, stored as a plain JSON file in the user's app data. ---

function getPromptsFilePath() {
  const dir = path.join(app.getPath('appData'), 'Frame Bench');
  fs.mkdirSync(dir, { recursive: true });
  return path.join(dir, 'frame-bench-prompts.json');
}

function loadPromptsFromDisk() {
  try {
    const raw = fs.readFileSync(getPromptsFilePath(), 'utf8');
    const parsed = JSON.parse(raw);
    return Array.isArray(parsed) ? parsed : [];
  } catch (err) {
    return [];
  }
}

function savePromptsToDisk(event, list) {
  try {
    fs.writeFileSync(getPromptsFilePath(), JSON.stringify(list, null, 2), 'utf8');
    return true;
  } catch (err) {
    return false;
  }
}

function registerFaceSwapHandler() {
  require('./face-swap-service')(ipcMain);
}

function registerPromptsEventHandlers() {
  ipcMain.handle('prompts:load', loadPromptsFromDisk);
  ipcMain.handle('prompts:save', savePromptsToDisk);
}

function registerLocalAssetHandlers() {
  ipcMain.handle('assets:getGifWorker', () =>
    fs.readFileSync(path.join(__dirname, 'vendor', 'gif.worker.js'), 'utf8')
  );
}

// --- Draw Things: send a frame to the Draw Things app running on this Mac
// (its local "API server", Settings → API Server → HTTP) and get the
// edited picture back. Nothing leaves the computer. ---

const DRAW_THINGS_DEFAULT_PORT = 7860;
const drawThingsJobs = new Map(); // jobId -> AbortController

function drawThingsBase(port) {
  const p = Number(port) || DRAW_THINGS_DEFAULT_PORT;
  return `http://127.0.0.1:${p}`;
}

async function drawThingsStatus(event, { port } = {}) {
  try {
    const ctrl = new AbortController();
    const timer = setTimeout(() => ctrl.abort(), 4000);
    const res = await fetch(drawThingsBase(port) + '/', { signal: ctrl.signal });
    clearTimeout(timer);
    let model = '';
    try {
      const json = await res.json();
      model = json.model || '';
    } catch (e) { /* older versions answer without JSON */ }
    return { ok: res.ok, model };
  } catch (err) {
    return { ok: false, error: err.name === 'AbortError' ? 'timeout' : err.message };
  }
}

async function drawThingsImg2Img(event, opts) {
  const { jobId, port, imageDataURL, prompt, negativePrompt, strength, seed, width, height } = opts;
  const base64 = String(imageDataURL || '').replace(/^data:[^;]+;base64,/, '');
  const ctrl = new AbortController();
  if (jobId) drawThingsJobs.set(jobId, ctrl);
  const body = {
    prompt: prompt || '',
    negative_prompt: negativePrompt || '',
    init_images: [base64],
    strength: Number(strength),
    seed: Number.isFinite(Number(seed)) ? Number(seed) : -1,
    width: Number(width),
    height: Number(height),
    batch_count: 1,
    batch_size: 1,
  };
  try {
    const res = await fetch(drawThingsBase(port) + '/sdapi/v1/img2img', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(body),
      signal: ctrl.signal,
    });
    const text = await res.text();
    if (!res.ok) throw new Error(`Draw Things answered ${res.status}: ${text.slice(0, 200)}`);
    const json = JSON.parse(text);
    const img = json.images && json.images[0];
    if (!img) throw new Error('Draw Things finished but sent back no picture.');
    return { ok: true, dataURL: img.startsWith('data:') ? img : 'data:image/png;base64,' + img };
  } catch (err) {
    if (err.name === 'AbortError') return { ok: false, cancelled: true, error: 'Stopped.' };
    const msg = /ECONNREFUSED|fetch failed/i.test(err.message)
      ? 'Could not reach Draw Things. Open Draw Things and turn on its API Server (HTTP).'
      : err.message;
    return { ok: false, error: msg };
  } finally {
    if (jobId) drawThingsJobs.delete(jobId);
  }
}

function drawThingsCancel(event, { jobId } = {}) {
  if (jobId && drawThingsJobs.has(jobId)) drawThingsJobs.get(jobId).abort();
  else drawThingsJobs.forEach((c) => c.abort());
  return true;
}

function registerDrawThingsHandlers() {
  ipcMain.handle('drawthings:status', drawThingsStatus);
  ipcMain.handle('drawthings:img2img', drawThingsImg2Img);
  ipcMain.handle('drawthings:cancel', drawThingsCancel);
}

// --- Frame-exact video export with FFmpeg (bundled in app/bin). The page
// sends every frame as a PNG; FFmpeg joins them at the exact frame rate and
// adds the original clip's sound. Output: ProRes 422 HQ (.mov) for Resolve,
// or high-quality H.264 (.mp4). ---

const exportJobs = new Map(); // jobId -> { dir, count, proc }

function findFfmpeg() {
  const candidates = [
    path.join(__dirname, 'bin', 'ffmpeg'),
    '/opt/homebrew/bin/ffmpeg',
    '/usr/local/bin/ffmpeg',
  ];
  return candidates.find((p) => { try { fs.accessSync(p, fs.constants.X_OK); return true; } catch (e) { return false; } }) || null;
}

const { reserveOutput, sendResult } = require('./return-bridge');

async function exportBegin(event, { suggestedName, format, returnToResolve }) {
  if (!findFfmpeg()) return { ok: false, error: 'The video tool (FFmpeg) is missing from this copy of ReelShift. Run the Update file again.' };
  const isMov = format !== 'mp4';
  const win = BrowserWindow.fromWebContents(event.sender);
  const filename = (path.basename(suggestedName || '') || 'ReelShift export') + (isMov ? '.mov' : '.mp4');
  let folder = os.homedir();
  try {
    const movies = app.getPath('movies');
    if (fs.statSync(movies).isDirectory()) folder = movies;
  } catch {
    // The native Movies folder may be unavailable. Start in the user's home folder.
  }
  if (returnToResolve) {
    const outPath = await reserveOutput(isMov ? 'mov' : 'mp4');
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'frame-bench-export-'));
    const jobId = path.basename(dir);
    exportJobs.set(jobId, { dir, count: 0, proc: null, outPath });
    return { ok: true, jobId, outPath };
  }
  const choice = await dialog.showSaveDialog(win, {
    title: 'Export video',
    defaultPath: path.join(folder, filename),
    filters: [isMov ? { name: 'ProRes movie', extensions: ['mov'] } : { name: 'MP4 video', extensions: ['mp4'] }],
  });
  if (choice.canceled || !choice.filePath) return { ok: false, cancelled: true };
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'frame-bench-export-'));
  const jobId = path.basename(dir);
  exportJobs.set(jobId, { dir, count: 0, proc: null, outPath: choice.filePath });
  return { ok: true, jobId, outPath: choice.filePath };
}

function exportFrame(event, { jobId, index, bytes }) {
  const job = exportJobs.get(jobId);
  if (!job) throw new Error('Export was cancelled.');
  const name = 'f' + String(index).padStart(6, '0') + '.png';
  fs.writeFileSync(path.join(job.dir, name), Buffer.from(bytes));
  job.count = Math.max(job.count, index + 1);
  return true;
}

function exportAudioSource(event, { jobId, bytes, ext }) {
  const job = exportJobs.get(jobId);
  if (!job) throw new Error('Export was cancelled.');
  const p = path.join(job.dir, 'source' + (ext || '.mov'));
  fs.writeFileSync(p, Buffer.from(bytes));
  return p;
}

function sourceTimecode(ffmpeg, sourcePath, offset, fps) {
  const probe = spawnSync(ffmpeg, ['-hide_banner', '-i', sourcePath], { encoding: 'utf8', timeout: 4000, maxBuffer: 1024 * 1024 });
  const output = probe.stderr || '';
  const rateMatch = output.match(/\b(\d+(?:\.\d+)?) fps\b/);
  const match = output.match(/\btimecode\s*:\s*(\d\d):(\d\d):(\d\d)([:;])(\d\d)/i);
  if (!match || !rateMatch) return null;
  const sourceFps = Number(rateMatch[1]);
  const nominal = Math.round(sourceFps);
  if (Math.round(fps) !== nominal || Math.abs(fps - sourceFps) > 0.1) return null;
  const [, hours, minutes, seconds, separator, frame] = match;
  const totalMinutes = Number(hours) * 60 + Number(minutes);
  let tcFrames = ((totalMinutes * 60 + Number(seconds)) * nominal) + Number(frame);
  if (separator === ';') {
    if (![30, 60].includes(nominal) || Math.abs(fps - nominal * 1000 / 1001) > 0.005) return null;
    const drop = nominal === 60 ? 4 : 2;
    const perTen = nominal * 600 - drop * 9;
    const perMinute = nominal * 60 - drop;
    tcFrames -= drop * (totalMinutes - Math.floor(totalMinutes / 10));
    const actual = (tcFrames + Math.round(offset * fps)) % (perTen * 144);
    const remainder = actual % perTen;
    tcFrames = actual + drop * (9 * Math.floor(actual / perTen) +
      Math.max(0, Math.floor((remainder - drop) / perMinute)));
  } else {
    tcFrames += Math.round(offset * fps);
  }
  const wholeSeconds = Math.floor(tcFrames / nominal);
  const pad = n => String(n).padStart(2, '0');
  return [Math.floor(wholeSeconds / 3600) % 24, Math.floor(wholeSeconds / 60) % 60, wholeSeconds % 60].map(pad).join(':') +
    separator + pad(tcFrames % nominal);
}

function writeResolveTimeline({ ffmpeg, destination, source, fps, width, height, sourceDuration, patchOffset, patchFrames, trimHead, trimTail, upscale, timecode }) {
  const probe = spawnSync(ffmpeg, ['-hide_banner', '-i', source], {
    encoding: 'utf8', timeout: 4000, maxBuffer: 1024 * 1024,
  });
  if (!/Stream #.*Video:/.test(probe.stderr || '')) throw new Error('The original clip could not be read.');
  const audio = /Stream #.*Audio:/.test(probe.stderr);
  const sourceTC = sourceTimecode(ffmpeg, source, 0, fps);
  const sourceStart = timecodeFrames(sourceTC, fps);
  const patchStart = timecodeFrames(timecode, fps);
  const total = Math.max(Math.round(sourceDuration * fps), patchOffset + patchFrames - trimTail);
  const cutIn = patchOffset + trimHead;
  const cutLength = patchFrames - trimHead - trimTail;
  const cutOut = cutIn + cutLength;
  if (!Number.isSafeInteger(total) || cutIn < 0 || cutLength <= 0 || cutOut > total || !width || !height) {
    throw new Error('The timeline range is invalid.');
  }
  // Use the exact export rate, including decimal rates, for every timeline position.
  const rateString = String(fps);
  const precision = rateString.split('.')[1]?.length || 0;
  const denominator = 10 ** precision;
  const numerator = Math.round(fps * denominator);
  const seconds = frame => frame ? `${frame * denominator}/${numerator}s` : '0s';
  const escape = value => String(value).replace(/[&<>"']/g, ch => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&apos;'}[ch]));
  const asset = (id, file, start, count, format, hasAudio) =>
    `<asset id="${id}" name="${escape(path.basename(file))}" start="${seconds(start)}" duration="${seconds(count)}" hasVideo="1" hasAudio="${hasAudio ? 1 : 0}" format="${format}"><media-rep kind="original-media" src="${escape(pathToFileURL(file).href)}"/></asset>`;
  const clip = (id, name, offset, start, count) =>
    `<asset-clip ref="${id}" name="${escape(name)}" offset="${seconds(sourceStart + offset)}" start="${seconds(start)}" duration="${seconds(count)}"/>`;
  const base = path.basename(source);
  const patch = path.basename(destination);
  const entries = [];
  if (cutIn) entries.push(clip('r3', base, 0, sourceStart, cutIn));
  entries.push(clip('r4', patch, cutIn, patchStart + trimHead, cutLength));
  if (cutOut < total) entries.push(clip('r3', base, cutOut, sourceStart + cutOut, total - cutOut));
  const mode = sourceTC?.includes(';') ? 'DF' : 'NDF';
  const size = upscale ? 2 : 1;
  const patchProbe = spawnSync(ffmpeg, ['-hide_banner', '-i', destination], { encoding: 'utf8', timeout: 4000, maxBuffer: 1024 * 1024 });
  const xml = `<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE fcpxml>
<fcpxml version="1.10">
  <resources>
    <format id="r1" frameDuration="${seconds(1)}" width="${width}" height="${height}"/>
    <format id="r2" frameDuration="${seconds(1)}" width="${width * size}" height="${height * size}"/>
    ${asset('r3', source, sourceStart, total, 'r1', audio)}
    ${asset('r4', destination, patchStart, patchFrames, 'r2', /Stream #.*Audio:/.test(patchProbe.stderr || ''))}
  </resources>
  <library><event name="ReelShift"><project name="${escape(path.parse(destination).name)}">
    <sequence format="r1" duration="${seconds(total)}" tcStart="${seconds(sourceStart)}" tcFormat="${mode}">
      <spine>
        ${entries.join('\n        ')}
      </spine>
    </sequence>
  </project></event></library>
</fcpxml>
`;
  const stem = path.join(path.dirname(destination), path.parse(destination).name);
  for (let suffix = 0; ; suffix++) {
    const xmlPath = stem + (suffix ? ` (${suffix + 1})` : '') + '.fcpxml';
    try {
      fs.writeFileSync(xmlPath, xml, { flag: 'wx' });
      return xmlPath;
    } catch (error) {
      if (error.code !== 'EEXIST') throw error;
    }
  }
}

function timecodeFrames(timecode, fps) {
  if (!timecode) return 0;
  const [hours, minutes, seconds, frames] = timecode.split(/[:;]/).map(Number);
  const totalMinutes = hours * 60 + minutes;
  const nominal = Math.round(fps);
  const drop = timecode.includes(';') ? (nominal === 60 ? 4 : 2) : 0;
  return (totalMinutes * 60 + seconds) * nominal + frames - drop * (totalMinutes - Math.floor(totalMinutes / 10));
}

function exportFinish(event, { jobId, fps, format, audioPath, audioStart, keepAudio = true, includeTimecode, upscale, outputSize, conform }) {
  const job = exportJobs.get(jobId);
  if (!job) return Promise.resolve({ ok: false, error: 'Export was cancelled.' });
  const ffmpeg = findFfmpeg();
  const isMov = format !== 'mp4';
  const rate = String(Number(fps) || 30);
  const duration = job.count / (Number(fps) || 30);
  const args = ['-y', '-hide_banner', '-framerate', rate, '-i', path.join(job.dir, 'f%06d.png')];
  if (!ffmpeg) return Promise.resolve({ ok: false, error: 'The video tool (FFmpeg) is unavailable.' });
  const sourceExists = audioPath && fs.existsSync(audioPath);
  if (sourceExists && fs.existsSync(job.outPath) && fs.realpathSync(audioPath) === fs.realpathSync(job.outPath)) {
    return Promise.resolve({ ok: false, error: 'Choose a destination different from the original clip.' });
  }
  const offset = Math.max(0, Number(audioStart) || 0);
  const hasAudio = keepAudio && sourceExists;
  const timecode = isMov && includeTimecode && sourceExists ? sourceTimecode(ffmpeg, audioPath, offset, Number(rate)) : null;
  if (hasAudio) args.push('-ss', String(Math.max(0, Number(audioStart) || 0)), '-t', duration.toFixed(3), '-i', audioPath);
  args.push('-map', '0:v:0');
  if (hasAudio) args.push('-map', '1:a:0?');
  const colour = ['-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-color_range', 'tv'];
  const preset = ['1920x1080', '1080x1920', '1080x1080', '1080x1350', '1440x1080', '1080x1440']
    .includes(outputSize) ? outputSize.replace('x', ':') : '';
  const fit = preset ? preset + ':force_original_aspect_ratio=decrease:force_divisible_by=2:flags=lanczos:' : '';
  const padding = preset ? ',pad=' + preset + ':(ow-iw)/2:(oh-ih)/2:black,setsar=1' : '';
  const dimensions = upscale ? 'iw*2:ih*2:flags=lanczos:' : '';
  if (isMov) {
    args.push('-vf', 'scale=' + (fit || dimensions) + 'out_color_matrix=bt709:out_range=tv,format=yuv422p10le' + padding,
      '-c:v', 'prores_ks', '-profile:v', '3', '-vendor', 'apl0', ...colour);
    if (hasAudio) args.push('-c:a', 'pcm_s16le');
  } else {
    args.push('-vf', 'scale=' + (fit || dimensions || 'trunc(iw/2)*2:trunc(ih/2)*2:') + 'out_color_matrix=bt709:out_range=tv,format=yuv420p' + padding,
      '-c:v', 'libx264', '-preset', 'medium', '-crf', '16', ...colour, '-movflags', '+faststart');
    if (hasAudio) args.push('-c:a', 'aac', '-b:a', '256k');
  }
  if (timecode) args.push('-timecode', timecode);
  args.push('-r', rate, '-frames:v', String(job.count), job.outPath);

  return new Promise((resolve) => {
    const proc = spawn(ffmpeg, args);
    job.proc = proc;
    let log = '';
    proc.stderr.on('data', (d) => {
      const text = d.toString();
      log = (log + text).slice(-4000);
      const m = /frame=\s*(\d+)/g; let last = null, r;
      while ((r = m.exec(text))) last = r[1];
      if (last && !event.sender.isDestroyed()) event.sender.send('export:progress', { jobId, frame: Number(last), total: job.count });
    });
    proc.on('error', (err) => resolve({ ok: false, error: 'Could not start FFmpeg: ' + err.message }));
    proc.on('close', (code) => {
      const outPath = job.outPath;
      fs.rmSync(job.dir, { recursive: true, force: true });
      exportJobs.delete(jobId);
      if (code === 0) {
        let xmlPath, xmlError;
        if (isMov && conform && !preset) {
          try {
            if (!sourceExists || !conform.source || conform.source !== audioPath) throw new Error('Open the original clip from disk to create a timeline.');
            xmlPath = writeResolveTimeline({
              ...conform, ffmpeg, destination: outPath, fps: Number(rate),
              patchOffset: Math.round(offset * Number(rate)), patchFrames: job.count, upscale, timecode,
            });
          } catch (error) {
            xmlError = error.message;
          }
        }
        resolve({ ok: true, outPath, timecode, xmlPath, xmlError });
      }
      else resolve({ ok: false, error: job.cancelled ? 'Export stopped.' : 'FFmpeg could not finish: ' + log.split('\n').filter(Boolean).slice(-3).join(' ') });
    });
  });
}

function exportCancel(event, { jobId }) {
  const job = exportJobs.get(jobId);
  if (!job) return true;
  job.cancelled = true;
  if (job.proc) job.proc.kill('SIGTERM');
  else { fs.rmSync(job.dir, { recursive: true, force: true }); exportJobs.delete(jobId); }
  return true;
}

function registerExportHandlers() {
  ipcMain.handle('export:available', () => !!findFfmpeg());
  ipcMain.handle('export:begin', exportBegin);
  ipcMain.handle('resolve-media:return', async (event, payload) => {
    if (payload.png) {
      payload.output = await reserveOutput('png');
      await fs.promises.writeFile(payload.output, Buffer.from(payload.png));
      delete payload.png;
    }
    return sendResult(payload);
  });
  ipcMain.handle('export:frame', exportFrame);
  ipcMain.handle('export:audioSource', exportAudioSource);
  ipcMain.handle('export:finish', exportFinish);
  ipcMain.handle('export:cancel', exportCancel);
  ipcMain.handle('export:reveal', (e, { filePath }) => { shell.showItemInFolder(filePath); return true; });
}

app.whenReady().then(() => {
  registerDrawThingsHandlers();
  registerExportHandlers();
  registerPromptsEventHandlers();
  registerFaceSwapHandler();
  registerLocalAssetHandlers();
  buildMenu();
  createWindow();
  app.on('activate', () => {
    if (BrowserWindow.getAllWindows().length === 0) createWindow();
  });
});

app.on('window-all-closed', () => {
  if (process.platform !== 'darwin') app.quit();
});
