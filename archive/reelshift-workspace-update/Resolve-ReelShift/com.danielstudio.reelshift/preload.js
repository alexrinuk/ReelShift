const { contextBridge, ipcRenderer } = require('electron');
contextBridge.exposeInMainWorld('reelshift', {
  send: mode => ipcRenderer.invoke('reelshift:send', mode),
  onProgress: callback => ipcRenderer.on('reelshift:progress', (_, message) => callback(message)),
  import: () => ipcRenderer.invoke('reelshift:import')
});
