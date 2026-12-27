// Runs the College Planner website as a desktop app. The built site is inside
// the app (the `site` folder), so it works without internet.
const { app, BrowserWindow, Menu, net, protocol, session, shell } = require('electron');
const fs = require('node:fs');
const path = require('node:path');
const { pathToFileURL } = require('node:url');
const setUpUpdates = require('./updates');

const SITE = path.join(__dirname, 'site');
// Saved data belongs to this address: changing it would hide everyone's data.
const HOME = 'app://planner/';

protocol.registerSchemesAsPrivileged([
  { scheme: 'app', privileges: { standard: true, secure: true, supportFetchAPI: true, stream: true } },
]);

let win;
const boundsFile = () => path.join(app.getPath('userData'), 'window.json');

function savedBounds() {
  try {
    return JSON.parse(fs.readFileSync(boundsFile(), 'utf8'));
  } catch {
    return {};
  }
}

async function serve(request) {
  const url = new URL(request.url);
  let file;
  try {
    file = path.normalize(path.join(SITE, decodeURIComponent(url.pathname)));
  } catch {
    return new Response('Bad request', { status: 400 });
  }
  if (file === SITE + path.sep) file = path.join(SITE, 'index.html');
  if (url.host !== 'planner' || !file.startsWith(SITE + path.sep) || !fs.existsSync(file)) {
    return new Response('Not found', { status: 404 });
  }
  return net.fetch(pathToFileURL(file).toString());
}

function createWindow() {
  const { x, y, width = 1280, height = 820, maximized } = savedBounds();
  win = new BrowserWindow({
    width,
    height,
    minWidth: 380,
    minHeight: 560,
    show: false,
    backgroundColor: '#16182b',
    title: 'College Planner',
    webPreferences: { preload: path.join(__dirname, 'preload.js') },
  });
  // only reuse the old position if that screen is still connected
  if (Number.isInteger(x) && Number.isInteger(y)) {
    const { screen } = require('electron');
    const on = screen.getAllDisplays().some(({ workArea: a }) => x >= a.x - 20 && x < a.x + a.width - 100 && y >= a.y - 20 && y < a.y + a.height - 60);
    if (on) win.setPosition(x, y);
  }
  if (maximized) win.maximize();
  win.once('ready-to-show', () => win.show());
  win.on('close', () => {
    try {
      fs.writeFileSync(boundsFile(), JSON.stringify({ ...win.getNormalBounds(), maximized: win.isMaximized() }));
    } catch {
      // the window just opens at its normal size next time
    }
  });
  // the back and forward buttons on a mouse
  win.on('app-command', (_, command) => {
    const history = win.webContents.navigationHistory;
    if (command === 'browser-backward' && history.canGoBack()) history.goBack();
    if (command === 'browser-forward' && history.canGoForward()) history.goForward();
  });
  win.loadURL(HOME);
}

// Attached files open in their own window. Web links go to the normal browser.
app.on('web-contents-created', (_, contents) => {
  contents.setWindowOpenHandler(({ url }) => {
    if (url === '' || url === 'about:blank' || url.startsWith('blob:' + HOME)) {
      return { action: 'allow', overrideBrowserWindowOptions: { width: 1000, height: 800, title: 'College Planner', backgroundColor: '#ffffff' } };
    }
    if (/^https?:/.test(url)) shell.openExternal(url);
    return { action: 'deny' };
  });
  contents.on('will-navigate', (event) => {
    if (!event.url.startsWith(HOME) && !event.url.startsWith('blob:' + HOME)) event.preventDefault();
  });
});

if (!app.requestSingleInstanceLock()) {
  app.quit();
} else {
  app.on('second-instance', () => {
    if (!win) return;
    if (win.isMinimized()) win.restore();
    win.focus();
  });
  app.on('window-all-closed', () => app.quit());
  app.whenReady().then(() => {
    Menu.setApplicationMenu(null);
    const allowed = ['persistent-storage', 'clipboard-sanitized-write'];
    session.defaultSession.setPermissionRequestHandler((_, permission, done) => done(allowed.includes(permission)));
    protocol.handle('app', serve);
    createWindow();
    setUpUpdates(() => win);
  });
}
