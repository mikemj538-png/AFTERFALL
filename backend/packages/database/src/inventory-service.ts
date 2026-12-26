import type { PoolClient } from 'pg';
import { pool } from './pool.js';
import type { CharacterItemRecord } from './models.js';

export interface GrantItemInput {
  characterId: string;
  itemKey: string;
  quantity: number;
  metadata?: Record<string, unknown>;
}

/** Adds inventory stacks atomically. Only trusted backend/game-server code may call this. */
export async function grantItem(input: GrantItemInput): Promise<CharacterItemRecord[]> {
  if (!Number.isInteger(input.quantity) || input.quantity < 1 || input.quantity > 10000) {
    throw new TypeError('Item quantity must be an integer between 1 and 10000.');
  }

  const client: PoolClient = await pool.connect();
  try {
    await client.query('BEGIN');
    const character = await client.query(
      `SELECT id FROM characters WHERE id = $1 AND status = 'active' FOR UPDATE`,
      [input.characterId]
    );
    if (!character.rowCount) throw new Error('Active character was not found.');

    const definition = await client.query<{ max_stack: number }>(
      'SELECT max_stack FROM item_definitions WHERE item_key = $1',
      [input.itemKey]
    );
    const maxStack = definition.rows[0]?.max_stack;
    if (!maxStack) throw new Error('Item definition was not found.');

    let remaining = input.quantity;
    const changed: CharacterItemRecord[] = [];
    const existing = await client.query<CharacterItemRecord>(
      `SELECT * FROM character_items
       WHERE character_id = $1 AND item_key = $2 AND container_type = 'inventory'
         AND stack_count < $3
       ORDER BY slot_index ASC FOR UPDATE`,
      [input.characterId, input.itemKey, maxStack]
    );

    for (const stack of existing.rows) {
      if (remaining === 0) break;
      const amount = Math.min(maxStack - stack.stack_count, remaining);
      const updated = await client.query<CharacterItemRecord>(
        `UPDATE character_items SET stack_count = stack_count + $2
         WHERE id = $1 RETURNING *`,
        [stack.id, amount]
      );
      if (updated.rows[0]) changed.push(updated.rows[0]);
      remaining -= amount;
    }

    const slotResult = await client.query<{ next_slot: number }>(
      `SELECT COALESCE(MAX(slot_index), -1) + 1 AS next_slot
       FROM character_items WHERE character_id = $1 AND container_type = 'inventory'`,
      [input.characterId]
    );
    let nextSlot = slotResult.rows[0]?.next_slot ?? 0;
    while (remaining > 0) {
      const amount = Math.min(maxStack, remaining);
      const inserted = await client.query<CharacterItemRecord>(
        `INSERT INTO character_items
         (character_id, item_key, container_type, slot_index, stack_count, instance_data)
         VALUES ($1, $2, 'inventory', $3, $4, $5::jsonb)
         RETURNING *`,
        [input.characterId, input.itemKey, nextSlot, amount, JSON.stringify(input.metadata ?? {})]
      );
      if (inserted.rows[0]) changed.push(inserted.rows[0]);
      nextSlot += 1;
      remaining -= amount;
    }

    await client.query(
      `INSERT INTO audit_events (actor_account_id, event_type, target_type, target_id, metadata)
       SELECT account_id, 'inventory.item_granted', 'character', id::text, $2::jsonb
       FROM characters WHERE id = $1`,
      [input.characterId, JSON.stringify({ itemKey: input.itemKey, quantity: input.quantity })]
    );
    await client.query('COMMIT');
    return changed;
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
}

export async function equipInventoryItem(
  characterId: string,
  itemInstanceId: string,
  equipmentSlot: string
): Promise<CharacterItemRecord> {
  if (!/^[a-z][a-z0-9_-]{1,31}$/.test(equipmentSlot)) {
    throw new TypeError('Equipment slot is invalid.');
  }

  const client: PoolClient = await pool.connect();
  try {
    await client.query('BEGIN');
    await client.query(
      `SELECT id FROM characters WHERE id = $1 AND status = 'active' FOR UPDATE`,
      [characterId]
    ).then(result => {
      if (!result.rowCount) throw new Error('Active character was not found.');
    });

    const item = await client.query<{ id: string; item_key: string; instance_data: Record<string, unknown> }>(
      `SELECT ci.id, ci.item_key, ci.instance_data
       FROM character_items ci
       JOIN item_definitions d ON d.item_key = ci.item_key
       WHERE ci.id = $1 AND ci.character_id = $2
         AND ci.container_type = 'inventory' AND d.is_equippable = TRUE
       FOR UPDATE OF ci`,
      [itemInstanceId, characterId]
    );
    const selected = item.rows[0];
    if (!selected) throw new Error('Equippable inventory item was not found.');
    const definition = await client.query<{ slot: string | null }>(
      `SELECT definition->>'equipmentSlot' AS slot
       FROM item_definitions WHERE item_key = $1`,
      [selected.item_key]
    );
    if (definition.rows[0]?.slot !== equipmentSlot) {
      throw new Error('Item is not compatible with the requested equipment slot.');
    }

    const current = await client.query<{ id: string }>(
      `SELECT id FROM character_items
       WHERE character_id = $1 AND container_type = 'equipment' AND equipped_slot = $2
       FOR UPDATE`,
      [characterId, equipmentSlot]
    );
    if (current.rows[0]) {
      const freeSlot = await client.query<{ next_slot: number }>(
        `SELECT COALESCE(MAX(slot_index), -1) + 1 AS next_slot
         FROM character_items WHERE character_id = $1 AND container_type = 'inventory'`,
        [characterId]
      );
      await client.query(
        `UPDATE character_items SET container_type = 'inventory', slot_index = $2, equipped_slot = NULL
         WHERE id = $1`,
        [current.rows[0].id, freeSlot.rows[0]?.next_slot ?? 0]
      );
    }

    const updated = await client.query<CharacterItemRecord>(
      `UPDATE character_items
       SET container_type = 'equipment', slot_index = NULL, equipped_slot = $3
       WHERE id = $1 AND character_id = $2
       RETURNING *`,
      [itemInstanceId, characterId, equipmentSlot]
    );
    const result = updated.rows[0];
    if (!result) throw new Error('Equipping item failed.');

    await client.query(
      `INSERT INTO audit_events (event_type, target_type, target_id, metadata)
       VALUES ('inventory.item_equipped', 'character', $1, $2::jsonb)`,
      [characterId, JSON.stringify({ itemInstanceId, equipmentSlot })]
    );
    await client.query('COMMIT');
    return result;
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
}
