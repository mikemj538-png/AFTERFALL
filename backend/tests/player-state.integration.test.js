import test from 'node:test';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { createCharacter } from '../dist/packages/database/src/character-service.js';
import { applyCurrencyDelta, WalletError } from '../dist/packages/database/src/wallet-service.js';
import { grantItem } from '../dist/packages/database/src/inventory-service.js';
import { pool } from '../dist/packages/database/src/pool.js';

test('character creation initializes wallets and wallet changes are idempotent', async () => {
  const account = await pool.query('INSERT INTO accounts DEFAULT VALUES RETURNING id');
  const accountId = account.rows[0].id;
  const displayName = `svc_${randomUUID().replaceAll('-', '').slice(0, 16)}`;

  try {
    const character = await createCharacter({
      accountId, slotIndex: 0, characterName: displayName, classKey: 'recon'
    });
    assert.equal(character.account_id, accountId);

    const wallets = await pool.query(
      'SELECT currency_code, balance FROM character_wallets WHERE character_id = $1',
      [character.id]
    );
    assert.equal(wallets.rowCount, 2);

    const idempotencyKey = `grant_${randomUUID()}`;
    const first = await applyCurrencyDelta({
      characterId: character.id, currencyCode: 'credits', delta: 250n,
      reason: 'integration_test', idempotencyKey
    });
    const retry = await applyCurrencyDelta({
      characterId: character.id, currencyCode: 'credits', delta: 250n,
      reason: 'integration_test', idempotencyKey
    });
    assert.equal(first.duplicate, false);
    assert.equal(retry.duplicate, true);
    assert.equal(retry.ledger.balance_after, '250');

    await assert.rejects(
      applyCurrencyDelta({
        characterId: character.id, currencyCode: 'credits', delta: -500n,
        reason: 'integration_test_spend', idempotencyKey: `spend_${randomUUID()}`
      }),
      (error) => error instanceof WalletError && error.code === 'INSUFFICIENT_FUNDS'
    );

    await pool.query(
      `INSERT INTO item_definitions (item_key, display_name, category, max_stack)
       VALUES ($1, 'Integration Material', 'material', 10)
       ON CONFLICT (item_key) DO NOTHING`,
      [`test-material-${character.id}`]
    );
    const stacks = await grantItem({
      characterId: character.id, itemKey: `test-material-${character.id}`, quantity: 23
    });
    assert.equal(stacks.reduce((sum, item) => sum + item.stack_count, 0), 23);
    assert.ok(stacks.every(item => item.stack_count <= 10));
  } finally {
    await pool.query('DELETE FROM audit_events WHERE actor_account_id = $1', [accountId]);
    await pool.query('DELETE FROM accounts WHERE id = $1', [accountId]);
    await pool.end();
  }
});
