import type { RegionId } from '../../contracts/src/regions.js';

export type CharacterClass = 'assault' | 'recon' | 'medic' | 'engineer';
export type FactionKey = 'wardens' | 'iron-collective' | 'outcasts' | 'new-dawn';
export type WorldRegionKey = 'ashen-city' | 'deadwood' | 'iron-valley' | 'frostline' | 'red-desert' | 'haven';
export type PvpPolicy = 'safe' | 'limited' | 'contested' | 'pve_only';
export type CharacterStatus = 'active' | 'archived' | 'deleted';
export type ItemCategory = 'weapon' | 'armor' | 'consumable' | 'material' | 'quest' | 'cosmetic' | 'tool';
export type ItemContainer = 'inventory' | 'stash' | 'equipment';
export type CurrencyCode = 'credits' | 'premium_tokens';
export type MissionType = 'story' | 'side' | 'daily' | 'weekly' | 'expedition' | 'faction';
export type MissionStatus = 'active' | 'completed' | 'failed' | 'abandoned';
export type PartyStatus = 'open' | 'in_match' | 'disbanded';

export interface CharacterRecord {
  id: string;
  account_id: string;
  slot_index: number;
  character_name: string;
  class_key: CharacterClass;
  current_region_key: WorldRegionKey;
  level: number;
  experience: string;
  status: CharacterStatus;
  version: string;
  created_at: Date;
  updated_at: Date;
  last_seen_at: Date | null;
}

export interface CharacterStatRecord {
  character_id: string;
  stat_key: string;
  stat_value: string;
  updated_at: Date;
}

export interface ItemDefinitionRecord {
  item_key: string;
  display_name: string;
  category: ItemCategory;
  max_stack: number;
  is_tradeable: boolean;
  is_equippable: boolean;
  definition: Record<string, unknown>;
  created_at: Date;
}

export interface CharacterItemRecord {
  id: string;
  character_id: string;
  item_key: string;
  container_type: ItemContainer;
  slot_index: number | null;
  equipped_slot: string | null;
  stack_count: number;
  durability: string | null;
  instance_data: Record<string, unknown>;
  acquired_at: Date;
}

export interface CharacterWalletRecord {
  character_id: string;
  currency_code: CurrencyCode;
  balance: string;
  updated_at: Date;
}

export interface CurrencyLedgerRecord {
  id: string;
  character_id: string;
  currency_code: CurrencyCode;
  delta: string;
  balance_after: string;
  reason: string;
  idempotency_key: string;
  metadata: Record<string, unknown>;
  created_at: Date;
}

export interface FactionMembershipRecord {
  id: string;
  character_id: string;
  faction_key: FactionKey;
  reputation: number;
  joined_at: Date;
  left_at: Date | null;
}

export interface CharacterMissionRecord {
  id: string;
  character_id: string;
  mission_key: string;
  status: MissionStatus;
  progress: Record<string, unknown>;
  started_at: Date;
  completed_at: Date | null;
}

export interface CharacterAchievementRecord {
  character_id: string;
  achievement_key: string;
  progress: Record<string, unknown>;
  unlocked_at: Date | null;
  updated_at: Date;
}

export interface PartyRecord {
  id: string;
  leader_character_id: string;
  status: PartyStatus;
  created_at: Date;
  updated_at: Date;
}

export interface CharacterSessionLeaseRecord {
  character_id: string;
  session_id: string;
  region_id: RegionId;
  server_id: string;
  lease_expires_at: Date;
  updated_at: Date;
}

export interface CreateCharacterInput {
  accountId: string;
  slotIndex: number;
  characterName: string;
  classKey: CharacterClass;
  preferredWorldRegion?: WorldRegionKey;
}
