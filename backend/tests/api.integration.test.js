import test from 'node:test';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { spawn } from 'node:child_process';

const port = 4100;
const baseUrl = `http://127.0.0.1:${port}`;

async function waitForApi(child, getStartupError) {
  for (let attempt = 0; attempt < 50; attempt += 1) {
    if (getStartupError()) throw getStartupError();
    if (child.exitCode !== null) {
      throw new Error(`API process exited early with code ${child.exitCode}`);
    }
    try {
      const response = await fetch(`${baseUrl}/health/live`);
      if (response.ok) {
        await response.arrayBuffer();
        return;
      }
    } catch {
      // The server may still be starting.
    }
    await new Promise((resolve) => setTimeout(resolve, 200));
  }
  throw new Error('API did not become ready within 10 seconds.');
}

test('API starts, reports dependency readiness, validates requests, and shuts down', async () => {
  const child = spawn(process.execPath, ['dist/apps/api-gateway/src/server.js'], {
    cwd: process.cwd(),
    env: { ...process.env, PORT: String(port), LOG_LEVEL: 'silent' },
    stdio: 'ignore'
  });
  let startupError;
  child.once('error', (error) => { startupError = error; });

  try {
    await waitForApi(child, () => startupError);

    const live = await fetch(`${baseUrl}/health/live`);
    assert.equal(live.status, 200);
    assert.ok(live.headers.get('x-request-id'));
    await live.arrayBuffer();

    const ready = await fetch(`${baseUrl}/health/ready`);
    assert.equal(ready.status, 200);
    const readiness = await ready.json();
    assert.deepEqual(readiness.dependencies, { postgres: 'ok', redis: 'ok' });

    const missing = await fetch(`${baseUrl}/does-not-exist`);
    assert.equal(missing.status, 404);
    await missing.arrayBuffer();

    const malformed = await fetch(`${baseUrl}/v1/identity/registration-intent`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: '{'
    });
    assert.equal(malformed.status, 400);
    await malformed.arrayBuffer();

    const displayName = `CI_${randomUUID().replaceAll('-', '').slice(0, 12)}`;
    for (let request = 0; request < 8; request += 1) {
      const response = await fetch(`${baseUrl}/v1/identity/registration-intent`, {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ displayName, region: 'sa-east' })
      });
      assert.equal(response.status, 202);
      await response.arrayBuffer();
    }

    const limited = await fetch(`${baseUrl}/v1/identity/registration-intent`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ displayName, region: 'sa-east' })
    });
    assert.equal(limited.status, 429);
  } finally {
    if (child.exitCode === null) {
      const exited = new Promise((resolve, reject) => {
        child.once('error', reject);
        child.once('exit', (code, signal) => resolve({ code, signal }));
      });
      child.kill('SIGTERM');
      let timeout;
      try {
        const result = await Promise.race([
          exited,
          new Promise((_, reject) => {
            timeout = setTimeout(() => reject(new Error('API shutdown timed out.')), 15_000);
          })
        ]);
        assert.equal(result.code, 0);
      } finally {
        clearTimeout(timeout);
      }
    }
  }
});
