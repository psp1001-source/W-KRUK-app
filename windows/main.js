// W.KRUK Marki — Windows desktop app.
// Wraps the same web app as the iPhone version (../docs) in a native window.
const { app, BrowserWindow, Menu, shell, net } = require('electron');
const { Updater } = require('./updater');
const path = require('path');

const WEB_ROOT = app.isPackaged
  ? path.join(process.resourcesPath, 'web')
  : path.join(__dirname, '..', 'docs');

let mainWindow = null;

function createWindow() {
  mainWindow = new BrowserWindow({
    width: 1180,
    height: 840,
    minWidth: 400,
    minHeight: 600,
    show: false,
    title: 'W.KRUK Marki',
    backgroundColor: '#ffffff',
    autoHideMenuBar: true,
    webPreferences: {
      contextIsolation: true,
      sandbox: true,
      nodeIntegration: false,
      spellcheck: false,
    },
  });

  mainWindow.loadFile(path.join(WEB_ROOT, 'index.html'));
  mainWindow.once('ready-to-show', () => mainWindow.show());
  mainWindow.webContents.once('did-finish-load', startUpdateCheck);

  // Model links (marked by the web app) open in the in-app availability window;
  // other links to wkruk.pl etc. open in the user's default browser.
  mainWindow.webContents.setWindowOpenHandler(({ url }) => {
    if (isModelLink(url)) openAvailability(url);
    else if (/^https?:\/\//i.test(url)) shell.openExternal(url);
    return { action: 'deny' };
  });
  mainWindow.webContents.on('will-navigate', (event, url) => {
    if (!url.startsWith('file://')) {
      event.preventDefault();
      if (/^https?:\/\//i.test(url)) shell.openExternal(url);
    }
  });

  mainWindow.on('closed', () => { mainWindow = null; });
}

// ---------- Availability window ----------
// A model link from the app opens that model's page on wkruk.pl in an app window
// and presses W.KRUK's own "Sprawdź dostępność w salonie" button once, as the user
// would. The page loads and shows salon availability itself; the app reads nothing
// from it and stores nothing.
const MODEL_MARK = '#wkm-dostepnosc';
let availWindow = null;

function isModelLink(url) {
  try {
    const u = new URL(url);
    return u.protocol === 'https:' && /^(www\.)?wkruk\.pl$/.test(u.hostname) && u.hash === MODEL_MARK;
  } catch { return false; }
}

// Runs in the wkruk.pl page: waits for the button (it appears once the page has
// loaded the salon list), then clicks it. Gives up after 20 s and shows a note.
const AUTO_CLICK = `(() => new Promise((resolve) => {
  const label = /dost\u0119pno\u015b\u0107\\s+w\\s+salon/i;
  const deadline = Date.now() + 20000;
  const tick = () => {
    const btn = [...document.querySelectorAll('button')]
      .find((b) => label.test(b.innerText || b.textContent || '') && b.offsetParent !== null);
    if (btn) {
      btn.scrollIntoView({ block: 'center' });
      btn.click();
      return resolve('clicked');
    }
    if (Date.now() > deadline) return resolve('not-found');
    setTimeout(tick, 300);
  };
  tick();
}))()`;

const NOT_FOUND_NOTE = `(() => {
  const n = document.createElement('div');
  n.setAttribute('role', 'status');
  n.style.cssText = 'position:fixed;left:50%;bottom:24px;transform:translateX(-50%);z-index:2147483647;max-width:520px;' +
    'padding:14px 44px 14px 18px;border-radius:16px;background:#fdf2f6;color:#1f1a1d;font:14px/1.45 system-ui,sans-serif;' +
    'box-shadow:0 12px 34px -12px rgba(178,63,105,.45);border:1px solid rgba(212,93,135,.35)';
  n.textContent = 'Na tej stronie nie ma przycisku \u201eSprawd\u017a dost\u0119pno\u015b\u0107 w salonie\u201d \u2014 ten model mo\u017ce by\u0107 niedost\u0119pny w salonach albo strona W.KRUK si\u0119 zmieni\u0142a.';
  const x = document.createElement('button');
  x.textContent = '\u00d7';
  x.setAttribute('aria-label', 'Zamknij');
  x.style.cssText = 'position:absolute;right:10px;top:8px;border:0;background:none;font-size:22px;color:#b23f69;cursor:pointer';
  x.onclick = () => n.remove();
  n.appendChild(x);
  document.body.appendChild(n);
})()`;

function openAvailability(markedUrl) {
  const url = markedUrl.slice(0, markedUrl.length - MODEL_MARK.length);
  if (!availWindow) {
    availWindow = new BrowserWindow({
      width: 1100,
      height: 860,
      minWidth: 400,
      minHeight: 500,
      title: 'Dostępność w salonach W.KRUK',
      backgroundColor: '#ffffff',
      autoHideMenuBar: true,
      webPreferences: {
        partition: 'persist:wkruk',
        contextIsolation: true,
        sandbox: true,
        nodeIntegration: false,
        spellcheck: false,
      },
    });
    const wc = availWindow.webContents;
    // Pop-ups and links leaving wkruk.pl go to the default browser.
    wc.setWindowOpenHandler(({ url: u }) => {
      if (/^https?:\/\//i.test(u)) shell.openExternal(u);
      return { action: 'deny' };
    });
    wc.on('will-navigate', (event, u) => {
      let host = '';
      try { host = new URL(u).hostname; } catch {}
      if (!/(^|\.)wkruk\.pl$/.test(host)) {
        event.preventDefault();
        if (/^https?:\/\//i.test(u)) shell.openExternal(u);
      }
    });
    wc.on('page-title-updated', (event) => event.preventDefault());
    availWindow.on('closed', () => { availWindow = null; });
  }
  const win = availWindow;
  const wc = win.webContents;
  wc.once('did-finish-load', () => {
    wc.executeJavaScript(AUTO_CLICK, true)
      .then((result) => { if (result === 'not-found' && !win.isDestroyed()) return wc.executeJavaScript(NOT_FOUND_NOTE, true); })
      .catch(() => {});
  });
  win.loadURL(url);
  if (win.isMinimized()) win.restore();
  win.show();
  win.focus();
}

// ---------- Self-update ----------
// Every launch checks GitHub for a newer installer and downloads it in the background;
// it installs silently when the app is closed (see updater.js).
let updater = null;

function showNote(message) {
  if (!mainWindow || mainWindow.isDestroyed()) return;
  const js = `(() => {
    const t = document.getElementById('toast');
    if (!t) return;
    t.textContent = ${JSON.stringify(message)};
    t.classList.add('show');
    clearTimeout(window.__wkmToast);
    window.__wkmToast = setTimeout(() => t.classList.remove('show'), 7000);
  })()`;
  mainWindow.webContents.executeJavaScript(js, true).catch(() => {});
}

function startUpdateCheck() {
  if (updater || !app.isPackaged || process.platform !== 'win32') return;
  updater = new Updater({
    currentVersion: app.getVersion(),
    downloadDir: path.join(app.getPath('userData'), 'updates'),
    fetch: (url, init) => net.fetch(url, init),
    notify: showNote,
  });
  // Give the app a moment to settle before using the network.
  setTimeout(() => updater.check(), 3000);
}

// Only one window: launching the shortcut again focuses the running app.
if (!app.requestSingleInstanceLock()) {
  app.quit();
} else {
  app.on('second-instance', () => {
    if (!mainWindow) return;
    if (mainWindow.isMinimized()) mainWindow.restore();
    mainWindow.focus();
  });

  Menu.setApplicationMenu(null);
  app.whenReady().then(createWindow);
  app.on('window-all-closed', () => app.quit());
  app.on('will-quit', () => { if (updater) updater.installOnQuit(); });
}
