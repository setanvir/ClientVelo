import { test, describe, after } from 'node:test';
import assert from 'node:assert';
import http from 'node:http';
import fs from 'node:fs/promises';
import express from 'express';
import request from 'supertest';
import { apiRouter } from '../src/server-routes.js';
import { attachWebSocketServer, broadcastEvent } from '../src/ws.js';
import { PATHS } from '../src/store.js';

describe('Campaigns API & WebSocket Server', () => {
  const token = 'ws-test-token';
  const app = express();
  app.use('/api', (req, res, next) => {
    if (req.get('X-CV-Token') !== token) {
      res.status(401).json({ error: 'Unauthorized' });
      return;
    }
    next();
  });
  app.use(express.json());
  app.use('/api', apiRouter);

  after(async () => {
    await fs.rm(PATHS.campaigns, { force: true });
    await fs.rm(`${PATHS.campaigns}.lock`, { force: true });
  });

  test('GET /api/health returns service status', async () => {
    const res = await request(app).get('/api/health').set('X-CV-Token', token);
    assert.strictEqual(res.status, 200);
    assert.strictEqual(res.body.status, 'ok');
    assert.strictEqual(res.body.service, 'clientvelo-engine');
  });

  test('POST /api/campaigns validates input and persists campaign', async () => {
    const badRes = await request(app)
      .post('/api/campaigns')
      .set('X-CV-Token', token)
      .send({ name: 'A', niche: '', city: 'X', targetLeads: 0 });
    assert.strictEqual(badRes.status, 400);

    const createRes = await request(app)
      .post('/api/campaigns')
      .set('X-CV-Token', token)
      .send({
        name: 'Aruba Car Rental Sprint',
        niche: 'Car Rental',
        city: 'Aruba',
        targetLeads: 15,
        sendIntervalMinutes: 5,
      });
    assert.strictEqual(createRes.status, 201);
    assert.strictEqual(createRes.body.campaign.name, 'Aruba Car Rental Sprint');
    assert.strictEqual(createRes.body.campaign.isActive, true);

    const listRes = await request(app).get('/api/campaigns').set('X-CV-Token', token);
    assert.strictEqual(listRes.status, 200);
    assert.ok(listRes.body.campaigns.some((c: any) => c.name === 'Aruba Car Rental Sprint'));
  });

  test('WebSocket upgrade authenticates token and delivers broadcast events', async () => {
    const server = http.createServer(app);
    attachWebSocketServer(server, token);

    await new Promise<void>((resolve) => server.listen(0, '127.0.0.1', resolve));
    const addr = server.address() as { port: number };

    try {
      const ws = new WebSocket(`ws://127.0.0.1:${addr.port}/ws?token=${token}`);
      const messages: any[] = [];

      await new Promise<void>((resolve, reject) => {
        const timeout = setTimeout(() => reject(new Error('WS timeout')), 4000);
        ws.addEventListener('message', (event) => {
          messages.push(JSON.parse(String(event.data)));
          if (messages.length === 1) {
            broadcastEvent({
              type: 'lead_replied',
              title: 'Test Reply',
              message: 'Lead replied!',
            });
          } else if (messages.length >= 2) {
            clearTimeout(timeout);
            resolve();
          }
        });
        ws.addEventListener('error', (err) => {
          clearTimeout(timeout);
          reject(err);
        });
      });

      ws.close();
      assert.strictEqual(messages[0].type, 'connected');
      assert.strictEqual(messages[1].type, 'lead_replied');
      assert.strictEqual(messages[1].title, 'Test Reply');
    } finally {
      await new Promise<void>((resolve) => server.close(() => resolve()));
    }
  });
});
