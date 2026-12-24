const { app, BrowserWindow, dialog, ipcMain } = require('electron');
const { open } = require('node:fs/promises');
const path = require('node:path');

let window;
let ready = false;
let offer;
const pending = [];

app.on('open-file', (event, filePath) => {
  event.preventDefault();
  pending.push(filePath);
  if (app.isReady() && !window) app.emit('activate');
  void showNext();
});

async function showNext() {
  if (!ready || offer || !pending.length) return;
  const filePath = pending.shift();
  const target = window;
  const request = { filePath, target };
  offer = request;
  try {
    const choice = await dialog.showMessageBox(target, {
      type: 'question',
      title: 'Open source in ReelShift',
      message: 'Open ' + path.basename(filePath) + '?',
      detail: 'This loads a new source and replaces the media currently open in this window.',
      buttons: ['Open Source', 'Cancel'],
      defaultId: 0,
      cancelId: 1
    });
    if (offer === request && choice.response === 0 && !target.isDestroyed()) {
      request.accepted = true;
      target.webContents.send('resolve-media:open', filePath);
      return;
    }
  } catch (error) {
    console.error('ReelShift media handoff:', error);
  }
  if (offer === request) offer = undefined;
  void showNext();
}

ipcMain.handle('resolve-media:read', async (event, offset) => {
  if (!offer?.accepted || offer.target.webContents !== event.sender) {
    throw new Error('There is no approved source file.');
  }
  const chunkSize = 8 * 1024 * 1024;
  if (!Number.isSafeInteger(offset) || offset < 0 || offset % chunkSize !== 0) {
    throw new Error('Invalid file position.');
  }
  const handle = await open(offer.filePath, 'r');
  try {
    const chunk = Buffer.alloc(chunkSize);
    const { bytesRead } = await handle.read(chunk, 0, chunkSize, offset);
    return chunk.subarray(0, bytesRead);
  } finally {
    await handle.close();
  }
});

ipcMain.on('resolve-media:done', event => {
  if (offer?.target.webContents !== event.sender) return;
  offer = undefined;
  void showNext();
});

module.exports = function attachResolveMedia(target) {
  window = target;
  target.webContents.once('did-finish-load', () => {
    ready = true;
    void showNext();
  });
  target.on('closed', () => {
    if (window !== target) return;
    window = undefined;
    ready = false;
    offer = undefined;
  });
};
