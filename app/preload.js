// Runs with Node access, isolated from the page. Exposes only the
// local prompt storage and face-swap functions used by this app.
const { contextBridge, ipcRenderer, webUtils } = require('electron/renderer');

contextBridge.exposeInMainWorld('promptsAPI', {
  load: () => ipcRenderer.invoke('prompts:load'),
  save: (list) => ipcRenderer.invoke('prompts:save', list)
});

contextBridge.exposeInMainWorld('faceSwapAPI', {
  session: (command, payload) => ipcRenderer.invoke('face-swap:session', command, payload)
});

contextBridge.exposeInMainWorld('localAssetsAPI', {
  // Read the bundled GIF worker in the main process so the page can create
  // a local worker URL without downloading code from the internet.
  getGifWorker: () => ipcRenderer.invoke('assets:getGifWorker')
});

contextBridge.exposeInMainWorld('drawThingsAPI', {
  // Talks to the Draw Things app on this Mac through its local API server.
  status: (port) => ipcRenderer.invoke('drawthings:status', { port }),
  img2img: (opts) => ipcRenderer.invoke('drawthings:img2img', opts),
  cancel: (jobId) => ipcRenderer.invoke('drawthings:cancel', { jobId })
});

contextBridge.exposeInMainWorld('exportAPI', {
  // Frame-exact export with the bundled FFmpeg video tool.
  available: () => ipcRenderer.invoke('export:available'),
  begin: (opts) => ipcRenderer.invoke('export:begin', opts),
  frame: (jobId, index, bytes) => ipcRenderer.invoke('export:frame', { jobId, index, bytes }),
  audioSource: (jobId, bytes, ext) => ipcRenderer.invoke('export:audioSource', { jobId, bytes, ext }),
  finish: (opts) => ipcRenderer.invoke('export:finish', opts),
  cancel: (jobId) => ipcRenderer.invoke('export:cancel', { jobId }),
  reveal: (filePath) => ipcRenderer.invoke('export:reveal', { filePath }),
  onProgress: (fn) => ipcRenderer.on('export:progress', (e, data) => fn(data)),
  // Where a chosen file lives on disk (used to read the clip's sound).
  pathForFile: (file) => { try { return webUtils.getPathForFile(file) || ''; } catch (e) { return ''; } }
});

contextBridge.exposeInMainWorld('resolveMedia', {
  onOpen: callback => ipcRenderer.on('resolve-media:open', (_, filePath) => callback(filePath)),
  read: offset => ipcRenderer.invoke('resolve-media:read', offset),
  done: () => ipcRenderer.send('resolve-media:done'),
  sendResult: payload => ipcRenderer.invoke('resolve-media:return', payload)
});
