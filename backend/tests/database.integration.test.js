import test from 'node:test';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import pg from 'pg';

test('migrations create account tables and enforce platform identity uniqueness', async () => {
  const pool = new pg.Pool({ connectionString: process.env.DATABASE_URL });
  const client = await pool.connect();

  try {
    const tables = await client.query(
      `SELECT table_name
       FROM information_schema.tables
       WHERE table_schema = 'public'
         AND table_name = ANY($1::text[])`,
      [['accounts', 'player_profiles', 'audit_events', 'schema_migrations', 'account_identities']]
    );
    assert.equal(tables.rowCount, 5);

    await client.query('BEGIN');
    const firstAccount = await client.query(
      'INSERT INTO accounts DEFAULT VALUES RETURNING id'
    );
    const secondAccount = await client.query(
      'INSERT INTO accounts DEFAULT VALUES RETURNING id'
    );
    const firstId = firstAccount.rows[0].id as string;
    const secondId = secondAccount.rows[0].id as string;
    const displayName = `ci_${randomUUID().replaceAll('-', '').slice(0, 16)}`;
    const providerSubject = `ci_${randomUUID()}`;

    await client.query(
      'INSERT INTO player_profiles (account_id, display_name, preferred_region) VALUES ($1, $2, $3)',
      [firstId, displayName, 'sa-east']
    );
    await client.query(
      'INSERT INTO account_identities (account_id, provider, provider_subject) VALUES ($1, $2, $3)',
      [firstId, 'steam', providerSubject]
    );

    await assert.rejects(
      client.query(
        'INSERT INTO account_identities (account_id, provider, provider_subject) VALUES ($1, $2, $3)',
        [secondId, 'steam', providerSubject]
      ),
      (error: unknown) => typeof error === 'object' && error !== null &&
        'code' in error && error.code === '23505'
    );
  } finally {
    await client.query('ROLLBACK').catch(() => undefined);
    client.release();
    await pool.end();
  }
});
