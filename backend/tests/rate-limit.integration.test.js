import test from 'node:test';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import express from 'express';
import { createRateLimit } from '../dist/apps/api-gateway/src/middleware/rate-limit.js';
import { redis } from '../dist/packages/cache/src/redis.js';

test('Redis rate limiter allows the configured requests and rejects the next one', async () => {
  const app = express();
  app.get('/probe', createRateLimit({
    keyPrefix: `integration-${randomUUID()}`,
    maxRequests: 3,
    windowSeconds: 60
  }), (_req, res) => res.status(200).json({ status: 'ok' }));

  const server = app.listen(0, '127.0.0.1');
  try {
    await new Promise((resolve, reject) => {
      server.once('listening', resolve);
      server.once('error', reject);
    });

    const address = server.address();
    assert.ok(address && typeof address !== 'string');
    const url = `http://127.0.0.1:${address.port}/probe`;

    for (let i = 0; i < 3; i += 1) {
      const response = await fetch(url);
      assert.equal(response.status, 200);
      assert.equal(response.headers.get('ratelimit-remaining'), String(2 - i));
    }

    const limited = await fetch(url);
    assert.equal(limited.status, 429);
    assert.equal(limited.headers.get('ratelimit-limit'), '3');
    assert.ok(Number(limited.headers.get('retry-after')) >= 1);
  } finally {
    await new Promise((resolve) => server.close(resolve));
    redis.disconnect();
  }
});
