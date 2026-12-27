// Updates come from the GitHub releases of this project. The app looks for a
// new version when it starts; downloading and restarting wait for the user.
const { app, ipcMain } = require('electron');
const { autoUpdater } = require('electron-updater');

const HOURS = 60 * 60 * 1000;

module.exports = function setUpUpdates(getWindow) {
  // step: idle, checking, latest, available, downloading, ready or installing
  let state = { step: 'idle', current: app.getVersion(), next: '', percent: 0, failed: false };

  const send = () => {
    const win = getWindow();
    if (win && !win.isDestroyed()) win.webContents.send('updates', JSON.stringify(state));
  };
  const set = (change) => {
    state = { ...state, failed: false, ...change };
    send();
  };
  // after a failed update the button stays, so the user can try again
  const back = { downloading: 'available', installing: 'available' };
  const fail = () => set({ step: back[state.step] || 'idle', percent: 0, failed: true });

  autoUpdater.autoDownload = false;
  autoUpdater.autoInstallOnAppQuit = true; // downloaded but not restarted: install when the app closes
  autoUpdater.logger = null;
  autoUpdater.on('update-available', (info) => set({ step: 'available', next: info.version }));
  autoUpdater.on('update-not-available', () => set({ step: 'latest' }));
  autoUpdater.on('download-progress', (p) => {
    const percent = Math.floor(p.percent);
    if (state.step === 'downloading' && percent !== state.percent) set({ percent });
  });
  autoUpdater.on('update-downloaded', () => set({ step: 'ready', percent: 100 }));
  autoUpdater.on('error', fail);

  // failures also arrive as the 'error' event above
  const ignore = () => {};
  function check() {
    if (['checking', 'available', 'downloading', 'ready', 'installing'].includes(state.step)) return;
    set({ step: 'checking' });
    if (!autoUpdater.isUpdaterActive()) return fail(); // started with `npm start`, not installed
    autoUpdater.checkForUpdates().catch(ignore);
  }

  ipcMain.on('updates', (event, action) => {
    if (event.sender !== getWindow()?.webContents) return;
    if (action === 'state') send();
    if (action === 'check') check();
    if (action === 'download' && state.step === 'available') {
      set({ step: 'downloading', percent: 0 });
      autoUpdater.downloadUpdate().catch(ignore);
    }
    if (action === 'install' && state.step === 'ready') {
      set({ step: 'installing' });
      // Windows can take a while to scan the installer, so show the message first.
      // The installer then shows its own progress and opens the app again.
      setTimeout(() => autoUpdater.quitAndInstall(false, true), 500);
    }
  });

  if (autoUpdater.isUpdaterActive()) {
    check();
    setInterval(check, 6 * HOURS);
  }
};
