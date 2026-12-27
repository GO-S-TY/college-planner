// The only thing the planner page can reach outside itself: the update button.
const { contextBridge, ipcRenderer } = require('electron');

contextBridge.exposeInMainWorld('plannerUpdates', {
  listen: (onState) => {
    ipcRenderer.on('updates', (_, state) => onState(state));
    ipcRenderer.send('updates', 'state');
  },
  act: (action) => ipcRenderer.send('updates', action),
});
