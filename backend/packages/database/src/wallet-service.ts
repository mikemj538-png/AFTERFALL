import type { PoolClient } from 'pg';
import { pool } from './pool.js';
import type { CurrencyCode, CurrencyLedgerRecord } from './models.js';

export interface ApplyCurrencyDeltaInput {
  characterId: string;
  currencyCode: CurrencyCode;
  delta: bigint;
  reason: string;
  idempotencyKey: string;
  metadata?: Record<string, unknown>;
}

export interface ApplyCurrencyDeltaResult {
  ledger: CurrencyLedgerRecord;
  duplicate: boolean;
}

export class WalletError extends Error {
  constructor(public readonly code: 'WALLET_NOT_FOUND' | 'INSUFFICIENT_FUNDS' | 'IDEMPOTENCY_CONFLICT', message: string) {
    super(message);
    this.name = 'WalletError';
  }
}

/**
 * Server-only wallet mutation. The wallet update and immutable ledger entry
 * are committed together; callers must supply a stable key for each operation.
 */
export async function applyCurrencyDelta(
  input: ApplyCurrencyDeltaInput
): Promise<ApplyCurrencyDeltaResult> {
  if (input.delta === 0n) throw new TypeError('Currency delta cannot be zero.');
  if (input.idempotencyKey.length < 1 || input.idempotencyKey.length > 128) {
    throw new TypeError('Idempotency key must contain 1–128 characters.');
  }
  if (!input.reason.trim()) throw new TypeError('A currency transaction reason is required.');

  const client: PoolClient = await pool.connect();
  try {
    await client.query('BEGIN');
    await client.query('SELECT pg_advisory_xact_lock(hashtextextended($1, 0))', [`afterfall:currency:${input.idempotencyKey}`]);

    const prior = await client.query<CurrencyLedgerRecord>(
      'SELECT * FROM currency_ledger WHERE idempotency_key = $1',
      [input.idempotencyKey]
    );
    const previous = prior.rows[0];
    if (previous) {
      const sameOperation = previous.character_id === input.characterId &&
        previous.currency_code === input.currencyCode &&
        BigInt(previous.delta) === input.delta &&
        previous.reason === input.reason;
      if (!sameOperation) throw new WalletError('IDEMPOTENCY_CONFLICT', 'Idempotency key was already used for a different operation.');
      await client.query('COMMIT');
      return { ledger: previous, duplicate: true };
    }

    const wallet = await client.query<{ balance: string }>(
      `SELECT balance FROM character_wallets
       WHERE character_id = $1 AND currency_code = $2 FOR UPDATE`,
      [input.characterId, input.currencyCode]
    );
    const currentBalance = wallet.rows[0]?.balance;
    if (currentBalance === undefined) throw new WalletError('WALLET_NOT_FOUND', 'Character wallet does not exist.');

    const nextBalance = BigInt(currentBalance) + input.delta;
    if (nextBalance < 0n) throw new WalletError('INSUFFICIENT_FUNDS', 'Wallet does not have enough currency.');
    if (nextBalance > 9223372036854775807n) throw new RangeError('Currency balance exceeds PostgreSQL BIGINT capacity.');

    await client.query(
      `UPDATE character_wallets SET balance = $3, updated_at = now()
       WHERE character_id = $1 AND currency_code = $2`,
      [input.characterId, input.currencyCode, nextBalance.toString()]
    );
    const inserted = await client.query<CurrencyLedgerRecord>(
      `INSERT INTO currency_ledger
       (character_id, currency_code, delta, balance_after, reason, idempotency_key, metadata)
       VALUES ($1, $2, $3, $4, $5, $6, $7::jsonb)
       RETURNING *`,
      [input.characterId, input.currencyCode, input.delta.toString(), nextBalance.toString(),
       input.reason, input.idempotencyKey, JSON.stringify(input.metadata ?? {})]
    );
    const ledger = inserted.rows[0];
    if (!ledger) throw new Error('Currency ledger insert returned no record.');

    await client.query(
      `INSERT INTO audit_events (actor_account_id, event_type, target_type, target_id, metadata)
       SELECT account_id, 'currency.changed', 'character', id::text, $2::jsonb
       FROM characters WHERE id = $1`,
      [input.characterId, JSON.stringify({ currencyCode: input.currencyCode, delta: input.delta.toString(), reason: input.reason })]
    );

    await client.query('COMMIT');
    return { ledger, duplicate: false };
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
}
