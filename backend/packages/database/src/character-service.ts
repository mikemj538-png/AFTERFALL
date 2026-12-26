import type { PoolClient } from 'pg';
import { pool } from './pool.js';
import type { CharacterRecord, CreateCharacterInput } from './models.js';

const NAME_PATTERN = /^[a-zA-Z0-9_-]+$/;

function validateCreateInput(input: CreateCharacterInput): void {
  if (!Number.isInteger(input.slotIndex) || input.slotIndex < 0 || input.slotIndex > 7) {
    throw new TypeError('Character slot must be an integer between 0 and 7.');
  }
  if (input.characterName.length < 3 || input.characterName.length > 24 ||
      !NAME_PATTERN.test(input.characterName)) {
    throw new TypeError('Character name must be 3–24 letters, numbers, underscores, or hyphens.');
  }
}

export async function createCharacter(input: CreateCharacterInput): Promise<CharacterRecord> {
  validateCreateInput(input);
  const region = input.preferredWorldRegion ?? 'haven';
  const client: PoolClient = await pool.connect();

  try {
    await client.query('BEGIN');
    const account = await client.query<{ status: string }>(
      'SELECT status FROM accounts WHERE id = $1 FOR UPDATE',
      [input.accountId]
    );
    const status = account.rows[0]?.status;
    if (!status || !['pending', 'active'].includes(status)) {
      throw new Error('Account is missing or cannot create characters.');
    }

    const classResult = await client.query<{ is_active: boolean }>(
      'SELECT is_active FROM character_classes WHERE class_key = $1',
      [input.classKey]
    );
    if (!classResult.rows[0]?.is_active) throw new Error('Character class is unavailable.');

    const regionResult = await client.query<{ is_active: boolean }>(
      'SELECT is_active FROM world_regions WHERE region_key = $1',
      [region]
    );
    if (!regionResult.rows[0]?.is_active) throw new Error('World region is unavailable.');

    const inserted = await client.query<CharacterRecord>(
      `INSERT INTO characters (account_id, slot_index, character_name, class_key, current_region_key)
       VALUES ($1, $2, $3, $4, $5)
       RETURNING * `,
      [input.accountId, input.slotIndex, input.characterName, input.classKey, region]
    );
    const character = inserted.rows[0];
    if (!character) throw new Error('Character creation returned no record.');

    await client.query(
      `INSERT INTO character_wallets (character_id, currency_code, balance)
       VALUES ($1, 'credits', 0), ($1, 'premium_tokens', 0)`,
      [character.id]
    );
    await client.query(
      `INSERT INTO audit_events (actor_account_id, event_type, target_type, target_id, metadata)
       VALUES ($1, 'character.created', 'character', $2, $3::jsonb)`,
      [input.accountId, character.id, JSON.stringify({ classKey: input.classKey, region, slotIndex: input.slotIndex })]
    );

    await client.query('COMMIT');
    return character;
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
}

export async function listCharactersForAccount(accountId: string): Promise<CharacterRecord[]> {
  const result = await pool.query<CharacterRecord>(
    `SELECT * FROM characters
     WHERE account_id = $1 AND status <> 'deleted'
     ORDER BY slot_index ASC`,
    [accountId]
  );
  return result.rows;
}

export async function archiveCharacter(
  accountId: string,
  characterId: string,
  expectedVersion: string
): Promise<boolean> {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const result = await client.query<{ id: string }>(
      `UPDATE characters
       SET status = 'archived', updated_at = now(), version = version + 1
       WHERE id = $1 AND account_id = $2 AND status = 'active' AND version = $3::bigint
       RETURNING id`,
      [characterId, accountId, expectedVersion]
    );
    if (!result.rowCount) {
      await client.query('COMMIT');
      return false;
    }
    await client.query(
      `INSERT INTO audit_events (actor_account_id, event_type, target_type, target_id)
       VALUES ($1, 'character.archived', 'character', $2)`,
      [accountId, characterId]
    );
    await client.query('COMMIT');
    return true;
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
}
