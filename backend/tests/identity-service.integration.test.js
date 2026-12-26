import test from 'node:test';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { linkExternalIdentity, IdentityLinkError } from '../dist/packages/database/src/identity-service.js';
import { pool } from '../dist/packages/database/src/pool.js';

test('external identity linking is idempotent, exclusive, and audited', async () => {
  const accounts = await pool.query('INSERT INTO accounts DEFAULT VALUES RETURNING id');
  const firstAccountId = accounts.rows[0].id;
  const second = await pool.query('INSERT INTO accounts DEFAULT VALUES RETURNING id');
  const secondAccountId = second.rows[0].id;
  const providerSubject = `integration-${randomUUID()}`;

  try {
    const firstLink = await linkExternalIdentity({
      accountId: firstAccountId,
      provider: 'steam',
      providerSubject
    });
    assert.equal(firstLink.created, true);

    const repeatedLink = await linkExternalIdentity({
      accountId: firstAccountId,
      provider: 'steam',
      providerSubject
    });
    assert.equal(repeatedLink.created, false);
    assert.equal(repeatedLink.identityId, firstLink.identityId);

    await assert.rejects(
      linkExternalIdentity({
        accountId: secondAccountId,
        provider: 'steam',
        providerSubject
      }),
      (error) => error instanceof IdentityLinkError && error.code === 'IDENTITY_ALREADY_LINKED'
    );

    await assert.rejects(
      linkExternalIdentity({
        accountId: firstAccountId,
        provider: 'steam',
        providerSubject: `other-${randomUUID()}`
      }),
      (error) => error instanceof IdentityLinkError && error.code === 'PROVIDER_ALREADY_LINKED'
    );

    const audit = await pool.query(
      `SELECT count(*)::int AS count
       FROM audit_events
       WHERE actor_account_id = $1 AND event_type = 'identity.linked' AND target_id = $2`,
      [firstAccountId, firstLink.identityId]
    );
    assert.equal(audit.rows[0].count, 1);
  } finally {
    const ids = [firstAccountId, secondAccountId];
    await pool.query('DELETE FROM audit_events WHERE actor_account_id = ANY($1::uuid[])', [ids]);
    await pool.query('DELETE FROM accounts WHERE id = ANY($1::uuid[])', [ids]);
    await pool.end();
  }
});
