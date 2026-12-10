const path = require('node:path');

const address = '127.0.0.1';
const expectedHost = `${address}:${process.env.PORT}`;
const origin = `http://${expectedHost}`;
const safeMethods = new Set(['GET', 'HEAD']);

function enforceLocalAccess(req, res, next) {
  const browserOrigin = req.get('origin');
  const crossSite = req.get('sec-fetch-site') === 'cross-site';
  if (req.get('host') !== expectedHost || crossSite || (browserOrigin && browserOrigin !== origin)) {
    return res.status(403).end();
  }
  if (!safeMethods.has(req.method) && browserOrigin !== origin) {
    return res.status(403).end();
  }
  res.set('X-Content-Type-Options', 'nosniff');
  res.set('Cross-Origin-Resource-Policy', 'same-origin');
  res.set('Content-Security-Policy', "frame-ancestors 'none'; base-uri 'none'");
  if (req.path === '/api/health' && process.env.BILINOTE_INSTANCE) {
    res.set('X-BiliNote-Instance', process.env.BILINOTE_INSTANCE);
    res.set('Cache-Control', 'no-store');
  }
  return next();
}

function serveClient(app, express) {
  const client = path.join(__dirname, 'dist');
  app.use((req, res, next) => {
    if (req.path === '/api' || req.path.startsWith('/api/')) {
      return res.sendStatus(404);
    }
    return next();
  });
  app.use(express.static(client, { redirect: false }));
}

const launcherPid = Number(process.env.BILINOTE_LAUNCHER_PID);
if (launcherPid) {
  setInterval(() => {
    if (process.ppid !== launcherPid) process.exit(0);
  }, 2000).unref();
}

module.exports = { address, enforceLocalAccess, serveClient };
