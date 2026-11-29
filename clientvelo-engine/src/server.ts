import express from 'express';
import type { Request, Response, NextFunction } from 'express';
import crypto from 'node:crypto';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { apiRouter } from './server-routes.js';
import { recoverJobsOnStartup, setJobsSimulatedMode } from './jobs.js';
import { attachWebSocketServer } from './ws.js';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const PUBLIC_DIR = path.join(__dirname, '..', 'public');

function isAllowedHost(host: string | undefined): boolean {
  if (!host) return false;
  if (
    host.startsWith('127.0.0.1:') ||
    host.startsWith('localhost:') ||
    host.startsWith('10.0.2.2:') ||
    host === '127.0.0.1' ||
    host === 'localhost'
  ) {
    return true;
  }
  const extraHosts = (process.env.ALLOWED_HOSTS || '')
    .split(',')
    .map((h) => h.trim())
    .filter(Boolean);
  return extraHosts.some((allowed) => host === allowed || host.startsWith(`${allowed}:`));
}

export async function startServer(port: number, demoMode: boolean = false) {
  const app = express();
  
  if (demoMode) {
    setJobsSimulatedMode(true);
  }
  
  await recoverJobsOnStartup();
  
  // Generate a random token for this session (or use configured API_SESSION_TOKEN in production)
  const sessionToken = process.env.API_SESSION_TOKEN?.trim() || crypto.randomBytes(32).toString('hex');

  // Security & Local Cross-Platform Client Middleware
  app.use((req: Request, res: Response, next: NextFunction) => {
    // 1. Host Header Validation (localhost, Android emulator 10.0.2.2, or configured ALLOWED_HOSTS)
    const host = req.get('host');
    if (!isAllowedHost(host)) {
      res.status(403).send('Forbidden: Invalid Host');
      return;
    }

    // 2. Local CORS for Flutter Web / Cross-Platform Dev Clients
    const origin = req.get('origin');
    if (
      origin &&
      (origin.startsWith('http://localhost:') ||
        origin.startsWith('http://127.0.0.1:') ||
        origin === process.env.CORS_ORIGIN)
    ) {
      res.setHeader('Access-Control-Allow-Origin', origin);
      res.setHeader('Vary', 'Origin');
      res.setHeader('Access-Control-Allow-Headers', 'Content-Type, X-CV-Token, Authorization');
      res.setHeader('Access-Control-Allow-Methods', 'GET, POST, PATCH, DELETE, OPTIONS');
    }

    if (req.method === 'OPTIONS') {
      res.status(204).end();
      return;
    }

    // 3. CSP (Content Security Policy)
    res.setHeader(
      'Content-Security-Policy',
      "default-src 'self'; script-src 'self' 'unsafe-inline' https://cdn.tailwindcss.com; style-src 'self' 'unsafe-inline'; img-src 'self' data:; connect-src 'self' ws: wss:;"
    );
    
    // 4. Prevent clickjacking and MIME sniffing
    res.setHeader('X-Frame-Options', 'DENY');
    res.setHeader('X-Content-Type-Options', 'nosniff');

    next();
  });

  // Serve static files from public directory
  app.use(express.static(PUBLIC_DIR, { index: false })); // we will serve index manually to inject token

  // Inject session token into index.html
  app.get('/', (req, res) => {
    // Basic template, in production we might read index.html and replace a placeholder.
    // For now, let's serve it from the file but set a cookie or just embed it.
    // Actually, let's just serve index.html and the client can get the token from a script tag.
    res.send(`
      <!DOCTYPE html>
      <html lang="en">
      <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>ClientVelo Engine</title>
        <link rel="icon" href="/assets/favicon.svg" type="image/svg+xml">
        <script src="https://cdn.tailwindcss.com"></script>
        <script>
          tailwind.config = {
            theme: {
              extend: {
                colors: {
                  cvnavy: '#0f172a',
                  cvslate: '#334155',
                  cvteal: '#0d9488',
                }
              }
            }
          }
        </script>
        <link rel="stylesheet" href="/styles.css">
      </head>
      <body class="bg-gray-50 text-cvslate h-screen flex overflow-hidden">
        <script>
          window.CV_TOKEN = "${sessionToken}";
        </script>
        <div id="app" class="flex w-full h-full"></div>
        <script type="module" src="/js/app.js"></script>
      </body>
      </html>
    `);
  });

  // API Token Validation Middleware
  app.use('/api', (req: Request, res: Response, next: NextFunction) => {
    const authHeader = req.get('Authorization');
    const bearerToken = authHeader?.startsWith('Bearer ') ? authHeader.slice(7).trim() : undefined;
    const providedToken = req.get('X-CV-Token') || bearerToken;
    if (!providedToken || providedToken !== sessionToken) {
      res.status(401).json({ error: 'Unauthorized' });
      return;
    }
    next();
  });

  app.use(express.json());
  
  // Attach API routes
  app.use('/api', apiRouter);

  const server = app.listen(port, process.env.HOST || '127.0.0.1', () => {
    console.log(`\nClientVelo Dashboard running at: http://127.0.0.1:${port}`);
    console.log(`WebSocket Stream endpoint: ws://127.0.0.1:${port}/ws?token=${sessionToken}`);
    console.log(`Session Token: ${sessionToken}`);
    if (demoMode) {
      console.log(`[DEMO MODE] Running with test data boundaries.`);
    }
    console.log(`Press Ctrl+C to stop.\n`);
  });

  attachWebSocketServer(server, sessionToken);

  // Graceful shutdown
  process.on('SIGINT', () => {
    console.log('\nShutting down dashboard...');
    server.close(() => {
      process.exit(0);
    });
  });
}
