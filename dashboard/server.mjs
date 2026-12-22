#!/usr/bin/env node
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { execFile } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const idx = process.argv.indexOf('--project');
const projectRoot = path.resolve(idx >= 0 ? process.argv[idx + 1] : process.cwd());
const port = Number(process.env.PORT || 4000);

const ALLOWED_ROOTS = [
  path.resolve(projectRoot, '.builder/artifacts'),
  path.resolve(projectRoot, '.builder/logs'),
  path.resolve(projectRoot, 'design'),
  path.resolve(projectRoot, 'docs'),
];
const MIME = {
  '.html': 'text/html; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.png': 'image/png',
  '.md': 'text/markdown; charset=utf-8',
  '.log': 'text/plain; charset=utf-8',
};

const clients = new Set();
let pendingAreas = new Set();
let debounceTimer = null;

function broadcast(areas) {
  const payload = `event: update\ndata: ${JSON.stringify({ areas: [...areas], t: new Date().toISOString() })}\n\n`;
  for (const res of clients) {
    try { res.write(payload); } catch {}
  }
}

for (const [folder, area] of [['.builder', 'status'], ['design', 'design'], ['docs', 'docs']]) {
  const target = path.join(projectRoot, folder);
  if (!fs.existsSync(target)) continue;
  try {
    fs.watch(target, { recursive: true }, (_ev, fname) => {
      if (!fname) return;
      const norm = String(fname).replace(/\\/g, '/');
      if (folder === '.builder' && norm.startsWith('artifacts/live')) return;
      pendingAreas.add(folder === '.builder' && norm.startsWith('logs/') ? 'log' : area);
      clearTimeout(debounceTimer);
      debounceTimer = setTimeout(() => {
        const a = pendingAreas;
        pendingAreas = new Set();
        broadcast(a);
      }, 300);
    });
  } catch {}
}

setInterval(() => {
  for (const res of clients) {
    try { res.write(': heartbeat\n\n'); } catch {}
  }
}, 15000);

function readTail(filePath, lines = 300) {
  if (!fs.existsSync(filePath)) return [];
  const raw = fs.readFileSync(filePath, 'utf8').split(/\r?\n/).filter(Boolean);
  return raw.slice(-lines);
}

const server = http.createServer((req, res) => {
  const u = new URL(req.url || '/', `http://localhost:${port}`);
  if (u.pathname === '/') {
    res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
    res.end(fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8'));
    return;
  }
  if (u.pathname === '/api/status') {
    const statusPath = path.join(projectRoot, '.builder/status.json');
    const status = fs.existsSync(statusPath) ? JSON.parse(fs.readFileSync(statusPath, 'utf8')) : null;
    const events = readTail(path.join(projectRoot, '.builder/events.jsonl'), 300).map((l) => {
      try { return JSON.parse(l); } catch { return { msg: l }; }
    });
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ status, events }));
    return;
  }
  if (u.pathname === '/api/log') {
    const rel = u.searchParams.get('path') || '';
    const lines = Math.min(Number(u.searchParams.get('lines') || 300), 2000);
    const logsRoot = path.resolve(projectRoot, '.builder/logs');
    const resolved = path.resolve(projectRoot, rel);
    if (!resolved.startsWith(logsRoot)) {
      res.writeHead(403); res.end('Forbidden'); return;
    }
    res.writeHead(200, { 'Content-Type': 'text/plain; charset=utf-8' });
    res.end(readTail(resolved, lines).join('\n'));
    return;
  }
  if (u.pathname === '/api/git') {
    execFile('git', ['log', '-n', '30', '--date=iso', '--pretty=format:%h|%ad|%s', '--name-status'],
      { cwd: projectRoot }, (err, stdout) => {
        if (err) {
          res.writeHead(200, { 'Content-Type': 'application/json' });
          res.end('[]');
          return;
        }
        const commits = [];
        let cur = null;
        for (const line of stdout.split(/\r?\n/)) {
          if (!line.trim()) continue;
          if (line.includes('|')) {
            const [hash, date, ...rest] = line.split('|');
            cur = { hash, date, subject: rest.join('|'), files: [] };
            commits.push(cur);
          } else if (cur) {
            cur.files.push(line);
          }
        }
        res.writeHead(200, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify(commits));
      });
    return;
  }
  if (u.pathname === '/events') {
    res.writeHead(200, {
      'Content-Type': 'text/event-stream',
      'Cache-Control': 'no-cache',
      Connection: 'keep-alive',
    });
    res.write('event: connected\ndata: {}\n\n');
    clients.add(res);
    req.on('close', () => clients.delete(res));
    return;
  }
  if (u.pathname.startsWith('/files/')) {
    const rel = decodeURIComponent(u.pathname.slice('/files/'.length));
    const resolved = path.resolve(projectRoot, rel);
    if (!ALLOWED_ROOTS.some((r) => resolved.startsWith(r))) {
      res.writeHead(403); res.end('Forbidden'); return;
    }
    if (!fs.existsSync(resolved) || fs.statSync(resolved).isDirectory()) {
      res.writeHead(404); res.end('Not found'); return;
    }
    const ext = path.extname(resolved).toLowerCase();
    res.writeHead(200, { 'Content-Type': MIME[ext] || 'application/octet-stream' });
    fs.createReadStream(resolved).pipe(res);
    return;
  }
  res.writeHead(404); res.end('Not found');
});

server.listen(port, () => console.log(`Builder dashboard running on http://localhost:${port}`));
