import test from 'node:test';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import {
  registerAccountFromVerifiedIdentity,
  AccountRegistrationError
} from '../dist/packages/database/src/identity-service.js';
import { pool } from '../dist/packages/database/src/pool.js';

test('verified identity registration creates one account and safely handles retries', async () => {
  const providerSubject = `register-${randomUUID()}`;
  const displayName = `Player_${randomUUID().replaceAll('-', '').slice(0, 12)}`;
  const createdIds = [];

  try {
    const first = await registerAccountFromVerifiedIdentity({
      displayName,
      region: 'sa-east',
      provider: 'epic',
      providerSubject
    });
    createdIds.push(first.accountId);
    assert.equal(first.created, true);
    assert.equal(first.displayName, displayName);

    const replay = await registerAccountFromVerifiedIdentity({
      displayName: `Other_${randomUUID().replaceAll('-', '').slice(0, 12)}`,
      region: 'eu-west',
      provider: 'epic',
      providerSubject
    });
    assert.equal(replay.created, false);
    assert.equal(replay.accountId, first.accountId);
    assert.equal(replay.displayName, displayName);
    assert.equal(replay.region, 'sa-east');

    await assert.rejects(
      registerAccountFromVerifiedIdentity({
        displayName,
        region: 'na-east',
        provider: 'steam',
        providerSubject: `different-${randomUUID()}`
      }),
      (error) => error instanceof AccountRegistrationError && error.code === 'DISPLAY_NAME_TAKEN'
    );

    const audit = await pool.query(
      `SELECT count(*)::int AS count
       FROM audit_events
       WHERE actor_account_id = $1 AND event_type = 'account.created'`,
      [first.accountId]
    );
    assert.equal(audit.rows[0].count, 1);
  } finally {
    if (createdIds.length) {
      await pool.query('DELETE FROM audit_events WHERE actor_account_id = ANY($1::uuid[])', [createdIds]);
      await pool.query('DELETE FROM accounts WHERE id = ANY($1::uuid[])', [createdIds]);
    }
    await pool.end();
  }
});
