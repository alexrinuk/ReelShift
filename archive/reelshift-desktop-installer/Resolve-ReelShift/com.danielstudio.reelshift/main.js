const { app, BrowserWindow, dialog, ipcMain } = require('electron');
const { execFile } = require('node:child_process');
const { mkdir, mkdtemp, readdir, stat } = require('node:fs/promises');
const path = require('node:path');
const { promisify } = require('node:util');
const { setTimeout: delay } = require('node:timers/promises');
const { startReceiver, saveOrigin, loadOrigin } = require('./return-bridge');
const sdk = require('./WorkflowIntegration.node');

const pluginId = 'com.danielstudio.reelshift';
let window;
let resolve;
let initialized = false;
let sending = false;
let returning = false;
let receiver;

function timecodeFrame(timecode, fps) {
  const match = /^(\d+):(\d\d):(\d\d)([:;])(\d\d)$/.exec(timecode);
  if (!match || !fps) return NaN;
  const hours = Number(match[1]);
  const minutes = Number(match[2]);
  const nominal = Math.round(fps);
  const frames = ((hours * 60 + minutes) * 60 + Number(match[3])) * nominal + Number(match[5]);
  const totalMinutes = hours * 60 + minutes;
  return match[4] === ';' ? frames - Math.round(nominal / 15) * (totalMinutes - Math.floor(totalMinutes / 10)) : frames;
}

async function captureOrigin(project, timeline, mode, item) {
  if (mode === 'source') return null;
  try {
    const projectId = await project.GetUniqueId();
    const timelineId = await timeline.GetUniqueId();
    const start = await timeline.GetStartFrame();
    const end = await timeline.GetEndFrame();
    const fps = Number(await timeline.GetSetting('timelineFrameRate'));
    let recordFrame = start;
    let endFrame = end;
    if (mode === 'clip') {
      recordFrame = await item.GetStart();
      endFrame = await item.GetEnd();
    }
    if (mode === 'frame') {
      const timecode = await timeline.GetCurrentTimecode();
      const current = timecodeFrame(timecode, fps);
      const first = timecodeFrame(await timeline.GetStartTimecode(), fps);
      const day = timecodeFrame('23:59:59' + (timecode.includes(';') ? ';' : ':') +
        String(Math.round(fps) - 1).padStart(2, '0'), fps) + 1;
      recordFrame = start + (current < first ? current - first + day : current - first);
      endFrame = recordFrame + 1;
    }
    if (projectId && timelineId && fps > 0 && Number.isInteger(recordFrame) &&
        Number.isInteger(endFrame) && recordFrame >= start && endFrame <= end && endFrame > recordFrame) {
      return { projectId, timelineId, recordFrame, endFrame, fps, mode };
    }
  } catch (error) {
    console.warn('Could not capture the Resolve timeline position:', error);
  }
  return null;
}

async function importReturn({ output, source, from, fps, count }) {
  if (sending || returning) throw new Error('Another Resolve transfer is running. Try again when it finishes.');
  returning = true;
  try {
    const project = await currentProject();
    const origin = await loadOrigin(source);
    if (origin && await project.GetUniqueId() !== origin.projectId) {
      throw new Error('Open the original Resolve project before sending this edit back.');
    }
    const mediaStorage = await resolve.GetMediaStorage();
    const clips = await mediaStorage.AddItemListToMediaPool([output]);
    if (!clips?.length) throw new Error('Resolve could not import the ReelShift result.');
    const imported = 'Added to the Resolve Media Pool.';
    if (!origin) return imported;

    try {
      const timeline = await project.GetCurrentTimeline();
      if (await timeline?.GetUniqueId() !== origin.timelineId) return imported + ' Open the original timeline for automatic placement.';
      const still = origin.mode === 'frame';
      if (still !== output.endsWith('.png')) return imported;
      if (!still && (!Number.isFinite(from) || from < 0 || !Number.isFinite(fps) || fps <= 0 ||
          !Number.isSafeInteger(count) || count < 1)) return imported;
      const recordFrame = origin.recordFrame + (still ? 0 : Math.round(from * origin.fps));
      const duration = still ? 1 : Math.round(count * origin.fps / fps);
      if (duration < 1 || recordFrame + duration > origin.endFrame) return imported + ' The edit falls outside the original range.';
      const trackIndex = Number(await timeline.GetTrackCount('video')) + 1;
      if (!Number.isSafeInteger(trackIndex) || !await timeline.AddTrack('video')) return imported;
      try {
        const pool = await project.GetMediaPool();
        const placed = await pool.AppendToTimeline([{
          mediaPoolItem: clips[0], startFrame: 0, endFrame: still ? 0 : count - 1,
          mediaType: 1, trackIndex, recordFrame
        }]);
        if (placed?.length) return 'Placed at the original position on video track V' + trackIndex + '.';
      } finally {
        const items = await timeline.GetItemListInTrack('video', trackIndex);
        if (Array.isArray(items) && items.length === 0) await timeline.DeleteTrack('video', trackIndex);
      }
      return imported + ' Resolve could not place the edit on the timeline.';
    } catch (error) {
      console.warn('Could not place the ReelShift edit:', error);
      return imported + ' Resolve could not place the edit on the timeline.';
    }
  } finally {
    returning = false;
  }
}

async function currentProject() {
  if (!initialized) {
    initialized = await sdk.InitializePromise(pluginId);
    if (!initialized) throw new Error('Could not connect to Resolve Studio.');
  }
  resolve ??= await sdk.GetResolvePromise();
  if (!resolve) throw new Error('Resolve Studio is unavailable.');
  const manager = await resolve.GetProjectManager();
  const project = await manager?.GetCurrentProject();
  if (!project) throw new Error('Open a Resolve project first.');
  return project;
}

async function transferDirectory(project, mode) {
  const settings = await Promise.resolve().then(() => project.GetSettings()).catch(() => null);
  for (const directory of [settings?.projectMediaLocation, settings?.cloudProjectMediaLocation]) {
    if (typeof directory !== 'string' || !path.isAbsolute(directory)) continue;
    if (!(await stat(directory).catch(() => null))?.isDirectory()) continue;
    const transfers = path.join(directory, 'ReelShift Transfers');
    try {
      await mkdir(transfers, { recursive: true });
      return await mkdtemp(path.join(transfers, mode + '-'));
    } catch (error) {
      if (!['EACCES', 'EPERM', 'EROFS', 'ENOENT', 'ENOTDIR'].includes(error.code)) throw error;
    }
  }

  const choice = await dialog.showOpenDialog(window, {
    title: 'Choose this Resolve project’s media folder',
    message: 'ReelShift will save the export in a ReelShift Transfers subfolder.',
    buttonLabel: 'Use This Folder',
    properties: ['openDirectory', 'createDirectory']
  });
  if (choice.canceled) return null;
  const transfers = path.join(choice.filePaths[0], 'ReelShift Transfers');
  await mkdir(transfers, { recursive: true });
  return mkdtemp(path.join(transfers, mode + '-'));
}

async function renderVideo(project, settings, progress) {
  if (await project.IsRenderingInProgress()) {
    throw new Error('Resolve is already rendering. Wait for that render to finish.');
  }

  const previousMode = await project.GetCurrentRenderMode();
  const previousFormat = await project.GetCurrentRenderFormatAndCodec();
  const codecs = await project.GetRenderCodecs('mp4');
  const h264 = Object.entries(codecs || {}).find(([name]) => /H[. ]?264/i.test(name));
  if (!h264) throw new Error('Resolve does not expose an H.264 MP4 encoder.');

  let job;
  try {
    if (!await project.SetCurrentRenderMode(1) ||
        !await project.SetCurrentRenderFormatAndCodec('mp4', h264[1]) ||
        !await project.SetRenderSettings({
          ...settings, ExportVideo: true, ExportAudio: true
        })) {
      throw new Error('Resolve rejected the MP4 render settings.');
    }
    job = await project.AddRenderJob();
    if (!job) throw new Error('Resolve could not queue the render.');
  } finally {
    if (previousFormat?.format && previousFormat?.codec) {
      await project.SetCurrentRenderFormatAndCodec(previousFormat.format, previousFormat.codec);
    }
    if (previousMode === 0 || previousMode === 1) await project.SetCurrentRenderMode(previousMode);
  }

  if (!await project.StartRendering(job)) {
    throw new Error('Resolve could not start the render. Check the Deliver page.');
  }
  let idleChecks = 0;
  for (;;) {
    const state = await project.GetRenderJobStatus(job);
    const status = String(state?.JobStatus || '');
    if (/^complete(d)?$/i.test(status)) break;
    if (/fail|cancel|abort|error/i.test(status)) {
      throw new Error('Resolve render ' + status.toLowerCase() + '. Check the Deliver page.');
    }
    const active = await project.IsRenderingInProgress();
    idleChecks = active ? 0 : idleChecks + 1;
    if (idleChecks >= 5) throw new Error('Resolve stopped before completing the render.');
    const percent = Number(state?.CompletionPercentage);
    progress(Number.isFinite(percent) ? 'Rendering in Resolve… ' + percent + '%' : 'Rendering in Resolve…');
    await delay(1000);
  }

  const outputs = await readdir(settings.TargetDir);
  const output = outputs.find(name => /\.mp4$/i.test(name));
  if (!output) throw new Error('Resolve finished without producing an MP4 file.');
  return path.join(settings.TargetDir, output);
}

ipcMain.handle('reelshift:send', async (event, mode) => {
  if (!['frame', 'clip', 'timeline', 'source'].includes(mode)) throw new Error('Choose a send option.');
  if (sending || returning) throw new Error('A ReelShift transfer is already running.');
  sending = true;
  try {
    const bundle = '/Applications/ReelShift.app';
    if (!(await stat(path.join(bundle, 'Contents/Resources/app/resolve-media.js')).catch(() => null))?.isFile()) {
      throw new Error('Install the ReelShift app update that comes with this integration.');
    }
    const project = await currentProject();
    const timeline = await project.GetCurrentTimeline();
    if (!timeline) throw new Error('Open a timeline first.');
    let item;
    if (mode === 'clip' || mode === 'source') {
      item = await timeline.GetCurrentVideoItem();
      if (!item) throw new Error('Move the playhead over a video clip.');
    }

    let origin;
    let source;
    if (mode === 'source') {
      const clip = await item.GetMediaPoolItem();
      source = await clip?.GetClipProperty('File Path');
      if (!source || !path.isAbsolute(source)) {
        throw new Error('Move the playhead over a video clip with a local source file.');
      }
    } else {
      const directory = await transferDirectory(project, mode);
      if (!directory) return 'Transfer cancelled.';
      origin = await captureOrigin(project, timeline, mode, item);
      if (mode === 'frame') {
        source = path.join(directory, 'Resolve Frame.png');
        if (!await project.ExportCurrentFrameAsStill(source)) {
          throw new Error('Resolve could not export the frame. Move the playhead onto picture and try again.');
        }
      } else {
        const settings = {
          TargetDir: directory,
          CustomName: mode === 'clip' ? 'Resolve Clip' : 'Resolve Timeline',
          SelectAllFrames: mode === 'timeline'
        };
        if (mode === 'clip') {
          const start = await item.GetStart();
          const end = await item.GetEnd();
          if (!Number.isInteger(start) || !Number.isInteger(end) || end <= start) {
            throw new Error('Resolve could not determine the clip range.');
          }
          settings.MarkIn = start;
          settings.MarkOut = end - 1;
        }
        source = await renderVideo(project, settings, message => {
          if (!event.sender.isDestroyed()) event.sender.send('reelshift:progress', message);
        });
      }
    }

    if (!(await stat(source).catch(() => null))?.isFile()) {
      throw new Error('The transfer file is missing or inaccessible.');
    }
    if (origin) {
      await saveOrigin(source, origin).catch(error => console.warn('Could not save the Resolve position:', error));
    }
    await promisify(execFile)('/usr/bin/open', ['-a', bundle, source]);
    return 'Sent ' + path.basename(source) + '. Confirm the import in ReelShift.';
  } finally {
    sending = false;
  }
});

ipcMain.handle('reelshift:import', async () => {
  const choice = await dialog.showOpenDialog(window, {
    title: 'Choose a ReelShift export',
    properties: ['openFile'],
    filters: [{ name: 'Video and images', extensions: ['mov', 'mp4', 'm4v', 'mxf', 'avi', 'png', 'jpg', 'jpeg', 'tif', 'tiff', 'dpx', 'exr'] }]
  });
  if (choice.canceled) return 'Import cancelled.';
  await currentProject();
  const mediaStorage = await resolve.GetMediaStorage();
  const [file] = choice.filePaths;
  const clips = await mediaStorage.AddItemListToMediaPool([file]);
  if (!clips?.length) throw new Error('Resolve did not import this file. Check the format and codec.');
  return 'Imported ' + path.basename(file) + ' into the Media Pool.';
});

app.whenReady().then(() => {
  window = new BrowserWindow({
    title: 'ReelShift', width: 540, height: 390,
    webPreferences: { preload: path.join(__dirname, 'preload.js'), sandbox: true, contextIsolation: true }
  });
  window.loadFile(path.join(__dirname, 'index.html'));
  startReceiver(importReturn).then(server => { receiver = server; }).catch(error => {
    console.error('Could not start ReelShift returns:', error);
  });
});
app.on('window-all-closed', () => app.quit());
app.on('will-quit', () => { receiver?.close(); if (initialized) sdk.CleanUp(); });
