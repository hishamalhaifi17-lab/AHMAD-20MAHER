const { app, BrowserWindow, shell } = require('electron');
const path = require('node:path');
const { pathToFileURL } = require('node:url');

const appFile = path.join(__dirname, '..', 'index.html');
const appUrl = pathToFileURL(appFile).href;

function openExternal(url) {
  if (url.startsWith('https://')) {
    void shell.openExternal(url);
  }
}

function createWindow() {
  const window = new BrowserWindow({
    width: 1440,
    height: 960,
    minWidth: 960,
    minHeight: 700,
    autoHideMenuBar: true,
    webPreferences: {
      contextIsolation: true,
      nodeIntegration: false,
      sandbox: true,
    },
  });

  window.webContents.setWindowOpenHandler(({ url }) => {
    openExternal(url);
    return { action: 'deny' };
  });

  window.webContents.on('will-navigate', (event, url) => {
    if (url !== appUrl && !url.startsWith(`${appUrl}#`)) {
      event.preventDefault();
      openExternal(url);
    }
  });

  void window.loadURL(appUrl);
}

app.whenReady().then(() => {
  app.setAppUserModelId('com.ahmadmaher.accounting');
  createWindow();

  app.on('activate', () => {
    if (BrowserWindow.getAllWindows().length === 0) createWindow();
  });
});

app.on('window-all-closed', () => {
  if (process.platform !== 'darwin') app.quit();
});
