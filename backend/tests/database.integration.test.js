import test from 'node:test';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import pg from 'pg';

test('migrations create account and persistent game-domain tables', async () => {
  const pool = new pg.Pool({ connectionString: process.env.DATABASE_URL });
  const client = await pool.connect();

  try {
    const expectedTables = [
      'accounts', 'player_profiles', 'audit_events', 'schema_migrations',
      'account_identities', 'world_regions', 'character_classes', 'factions',
      'item_definitions', 'mission_definitions', 'achievement_definitions',
      'crafting_recipes', 'crafting_recipe_ingredients', 'characters',
      'character_stats', 'character_items', 'character_wallets', 'currency_ledger',
      'faction_memberships', 'character_missions', 'character_achievements',
      'parties', 'party_members', 'account_relationships', 'character_session_leases'
    ];
    const tables = await client.query(
      `SELECT table_name
       FROM information_schema.tables
       WHERE table_schema = 'public'
         AND table_name = ANY($1::text[])`,
      [expectedTables]
    );
    assert.equal(tables.rowCount, expectedTables.length);

    const regions = await client.query(
      'SELECT region_key FROM world_regions ORDER BY region_key'
    );
    assert.equal(regions.rowCount, 6);

    await client.query('BEGIN');
    const account = await client.query('INSERT INTO accounts DEFAULT VALUES RETURNING id');
    const accountId = account.rows[0].id;
    const character = await client.query(
      `INSERT INTO characters (account_id, slot_index, character_name, class_key)
       VALUES ($1, 0, $2, 'recon') RETURNING id`,
      [accountId, `ci_${randomUUID().replaceAll('-', '').slice(0, 16)}`]
    );
    const characterId = character.rows[0].id;

    await client.query(
      `INSERT INTO character_wallets (character_id, currency_code, balance)
       VALUES ($1, 'credits', 100)`,
      [characterId]
    );
    await client.query(
      `INSERT INTO currency_ledger
       (character_id, currency_code, delta, balance_after, reason, idempotency_key)
       VALUES ($1, 'credits', 100, 100, 'test_grant', $2)`,
      [characterId, `ci_${randomUUID()}`]
    );

    await assert.rejects(
      client.query(
        `INSERT INTO character_wallets (character_id, currency_code, balance)
         VALUES ($1, 'credits', -1)`,
        [characterId]
      ),
      (error) => typeof error === 'object' && error !== null &&
        'code' in error && error.code === '23514'
    );
  } finally {
    await client.query('ROLLBACK').catch(() => undefined);
    client.release();
    await pool.end();
  }
});
