const { app, BrowserWindow, Menu, screen } = require('electron');
const path = require('node:path');

app.whenReady().then(() => {
  Menu.setApplicationMenu(null);
  const { width, height } = screen.getPrimaryDisplay().size;
  const handheld = process.argv.includes('--handheld') ||
    (!process.argv.includes('--desktop') && (process.env.SteamDeck === '1' || height <= 800));
  const win = new BrowserWindow({
    width: Math.min(width, 1280), height: Math.min(height, 800),
    fullscreen: !process.argv.includes('--windowed'),
    backgroundColor: '#0b1020',
    webPreferences: {
      sandbox: true, contextIsolation: true, nodeIntegration: false,
      autoplayPolicy: 'no-user-gesture-required',
    },
  });
  const page = win.webContents;
  page.setWindowOpenHandler(() => ({ action: 'deny' }));
  page.on('will-navigate', event => event.preventDefault());
  page.on('before-input-event', (event, input) => {
    if (input.type === 'keyDown' && input.key === 'F11' && !input.isAutoRepeat) {
      win.setFullScreen(!win.isFullScreen());
    }
  });
  function fit() {
    const [w, h] = win.getContentSize();
    if (w && h) page.setZoomFactor(Math.min(1, w / 1152, h / 720));
  }
  win.on('resize', fit);
  page.on('did-finish-load', fit);
  win.loadFile(path.join(__dirname, 'index.html'), {
    query: { desktopApp: '1', handheld: handheld ? '1' : '0' },
  });
});
app.on('window-all-closed', () => app.quit());
