-- AFTERFALL persistent game-domain foundation.
-- Runtime simulation (movement, AI ticks, physics, transient combat state) stays
-- in regional game servers and is deliberately not stored in these tables.

CREATE TABLE IF NOT EXISTS world_regions (
  region_key TEXT PRIMARY KEY,
  display_name VARCHAR(80) NOT NULL,
  pvp_policy TEXT NOT NULL CHECK (pvp_policy IN ('safe', 'limited', 'contested', 'pve_only')),
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

INSERT INTO world_regions (region_key, display_name, pvp_policy) VALUES
  ('ashen-city', 'Ashen City', 'limited'),
  ('deadwood', 'Deadwood', 'limited'),
  ('iron-valley', 'Iron Valley', 'contested'),
  ('frostline', 'Frostline', 'contested'),
  ('red-desert', 'Red Desert', 'contested'),
  ('haven', 'Haven', 'safe')
ON CONFLICT (region_key) DO NOTHING;

CREATE TABLE IF NOT EXISTS character_classes (
  class_key TEXT PRIMARY KEY,
  display_name VARCHAR(48) NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  is_active BOOLEAN NOT NULL DEFAULT TRUE
);

INSERT INTO character_classes (class_key, display_name, description) VALUES
  ('assault', 'Assault', 'Front-line combat specialist.'),
  ('recon', 'Recon', 'Scouting and information specialist.'),
  ('medic', 'Medic', 'Team support and recovery specialist.'),
  ('engineer', 'Engineer', 'Technology, repair, and utility specialist.')
ON CONFLICT (class_key) DO NOTHING;

CREATE TABLE IF NOT EXISTS factions (
  faction_key TEXT PRIMARY KEY,
  display_name VARCHAR(64) NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  is_active BOOLEAN NOT NULL DEFAULT TRUE
);

INSERT INTO factions (faction_key, display_name, description) VALUES
  ('wardens', 'The Wardens', 'Protectors of the remaining settlements.'),
  ('iron-collective', 'Iron Collective', 'An industrial coalition seeking control of resources.'),
  ('outcasts', 'The Outcasts', 'Independent survivors outside established powers.'),
  ('new-dawn', 'New Dawn', 'A movement seeking to rebuild society.')
ON CONFLICT (faction_key) DO NOTHING;

CREATE TABLE IF NOT EXISTS item_definitions (
  item_key TEXT PRIMARY KEY,
  display_name VARCHAR(96) NOT NULL,
  category TEXT NOT NULL CHECK (category IN ('weapon', 'armor', 'consumable', 'material', 'quest', 'cosmetic', 'tool')),
  max_stack INTEGER NOT NULL DEFAULT 1 CHECK (max_stack BETWEEN 1 AND 10000),
  is_tradeable BOOLEAN NOT NULL DEFAULT TRUE,
  is_equippable BOOLEAN NOT NULL DEFAULT FALSE,
  definition JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS mission_definitions (
  mission_key TEXT PRIMARY KEY,
  title VARCHAR(120) NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  region_key TEXT REFERENCES world_regions(region_key),
  mission_type TEXT NOT NULL CHECK (mission_type IN ('story', 'side', 'daily', 'weekly', 'expedition', 'faction')),
  repeatable BOOLEAN NOT NULL DEFAULT FALSE,
  requirements JSONB NOT NULL DEFAULT '{}'::jsonb,
  rewards JSONB NOT NULL DEFAULT '{}'::jsonb,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS achievement_definitions (
  achievement_key TEXT PRIMARY KEY,
  title VARCHAR(120) NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  criteria JSONB NOT NULL DEFAULT '{}'::jsonb,
  rewards JSONB NOT NULL DEFAULT '{}'::jsonb,
  is_active BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS crafting_recipes (
  recipe_key TEXT PRIMARY KEY,
  display_name VARCHAR(120) NOT NULL,
  output_item_key TEXT NOT NULL REFERENCES item_definitions(item_key),
  output_quantity INTEGER NOT NULL DEFAULT 1 CHECK (output_quantity > 0),
  required_character_level SMALLINT NOT NULL DEFAULT 1 CHECK (required_character_level BETWEEN 1 AND 100),
  station_key TEXT,
  is_active BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS crafting_recipe_ingredients (
  recipe_key TEXT NOT NULL REFERENCES crafting_recipes(recipe_key) ON DELETE CASCADE,
  item_key TEXT NOT NULL REFERENCES item_definitions(item_key),
  quantity INTEGER NOT NULL CHECK (quantity > 0),
  PRIMARY KEY (recipe_key, item_key)
);

CREATE TABLE IF NOT EXISTS characters (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  account_id UUID NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
  slot_index SMALLINT NOT NULL CHECK (slot_index BETWEEN 0 AND 7),
  character_name VARCHAR(24) NOT NULL CHECK (length(character_name) BETWEEN 3 AND 24),
  class_key TEXT NOT NULL REFERENCES character_classes(class_key),
  current_region_key TEXT NOT NULL DEFAULT 'haven' REFERENCES world_regions(region_key),
  level SMALLINT NOT NULL DEFAULT 1 CHECK (level BETWEEN 1 AND 100),
  experience BIGINT NOT NULL DEFAULT 0 CHECK (experience >= 0),
  status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'archived', 'deleted')),
  version BIGINT NOT NULL DEFAULT 1 CHECK (version > 0),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  last_seen_at TIMESTAMPTZ,
  UNIQUE (account_id, slot_index)
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_characters_name_ci
  ON characters (lower(character_name)) WHERE status <> 'deleted';
CREATE INDEX IF NOT EXISTS idx_characters_account_status
  ON characters (account_id, status);
CREATE INDEX IF NOT EXISTS idx_characters_region
  ON characters (current_region_key) WHERE status = 'active';

CREATE TABLE IF NOT EXISTS character_stats (
  character_id UUID NOT NULL REFERENCES characters(id) ON DELETE CASCADE,
  stat_key TEXT NOT NULL,
  stat_value BIGINT NOT NULL DEFAULT 0,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (character_id, stat_key)
);

CREATE TABLE IF NOT EXISTS character_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  character_id UUID NOT NULL REFERENCES characters(id) ON DELETE CASCADE,
  item_key TEXT NOT NULL REFERENCES item_definitions(item_key),
  container_type TEXT NOT NULL DEFAULT 'inventory' CHECK (container_type IN ('inventory', 'stash', 'equipment')),
  slot_index INTEGER,
  equipped_slot TEXT,
  stack_count INTEGER NOT NULL DEFAULT 1 CHECK (stack_count > 0),
  durability NUMERIC(6,2) CHECK (durability IS NULL OR durability BETWEEN 0 AND 100),
  instance_data JSONB NOT NULL DEFAULT '{}'::jsonb,
  acquired_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (
    (container_type = 'equipment' AND equipped_slot IS NOT NULL AND slot_index IS NULL AND stack_count = 1)
    OR
    (container_type <> 'equipment' AND equipped_slot IS NULL AND slot_index IS NOT NULL AND slot_index >= 0)
  )
);
CREATE UNIQUE INDEX IF NOT EXISTS uq_character_item_container_slot
  ON character_items (character_id, container_type, slot_index)
  WHERE container_type <> 'equipment';
CREATE UNIQUE INDEX IF NOT EXISTS uq_character_equipment_slot
  ON character_items (character_id, equipped_slot)
  WHERE container_type = 'equipment';
CREATE INDEX IF NOT EXISTS idx_character_items_owner
  ON character_items (character_id, container_type);

CREATE TABLE IF NOT EXISTS character_wallets (
  character_id UUID NOT NULL REFERENCES characters(id) ON DELETE CASCADE,
  currency_code TEXT NOT NULL CHECK (currency_code IN ('credits', 'premium_tokens')),
  balance BIGINT NOT NULL DEFAULT 0 CHECK (balance >= 0),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (character_id, currency_code)
);

CREATE TABLE IF NOT EXISTS currency_ledger (
  id BIGSERIAL PRIMARY KEY,
  character_id UUID NOT NULL,
  currency_code TEXT NOT NULL,
  delta BIGINT NOT NULL CHECK (delta <> 0),
  balance_after BIGINT NOT NULL CHECK (balance_after >= 0),
  reason TEXT NOT NULL,
  idempotency_key VARCHAR(128) NOT NULL UNIQUE,
  metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  FOREIGN KEY (character_id, currency_code)
    REFERENCES character_wallets(character_id, currency_code) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS idx_currency_ledger_character_created
  ON currency_ledger (character_id, created_at DESC);

CREATE TABLE IF NOT EXISTS faction_memberships (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  character_id UUID NOT NULL REFERENCES characters(id) ON DELETE CASCADE,
  faction_key TEXT NOT NULL REFERENCES factions(faction_key),
  reputation INTEGER NOT NULL DEFAULT 0,
  joined_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  left_at TIMESTAMPTZ
);
CREATE UNIQUE INDEX IF NOT EXISTS uq_faction_membership_current
  ON faction_memberships (character_id) WHERE left_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_faction_memberships_faction
  ON faction_memberships (faction_key, reputation DESC) WHERE left_at IS NULL;

CREATE TABLE IF NOT EXISTS character_missions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  character_id UUID NOT NULL REFERENCES characters(id) ON DELETE CASCADE,
  mission_key TEXT NOT NULL REFERENCES mission_definitions(mission_key),
  status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'completed', 'failed', 'abandoned')),
  progress JSONB NOT NULL DEFAULT '{}'::jsonb,
  started_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  completed_at TIMESTAMPTZ
);
CREATE INDEX IF NOT EXISTS idx_character_missions_owner_status
  ON character_missions (character_id, status);
CREATE INDEX IF NOT EXISTS idx_character_missions_key
  ON character_missions (mission_key);

CREATE TABLE IF NOT EXISTS character_achievements (
  character_id UUID NOT NULL REFERENCES characters(id) ON DELETE CASCADE,
  achievement_key TEXT NOT NULL REFERENCES achievement_definitions(achievement_key),
  progress JSONB NOT NULL DEFAULT '{}'::jsonb,
  unlocked_at TIMESTAMPTZ,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (character_id, achievement_key)
);

CREATE TABLE IF NOT EXISTS parties (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  leader_character_id UUID NOT NULL REFERENCES characters(id) ON DELETE CASCADE,
  status TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'in_match', 'disbanded')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS party_members (
  party_id UUID NOT NULL REFERENCES parties(id) ON DELETE CASCADE,
  character_id UUID NOT NULL REFERENCES characters(id) ON DELETE CASCADE,
  joined_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  left_at TIMESTAMPTZ,
  PRIMARY KEY (party_id, character_id)
);
CREATE UNIQUE INDEX IF NOT EXISTS uq_party_member_active
  ON party_members (character_id) WHERE left_at IS NULL;

CREATE TABLE IF NOT EXISTS account_relationships (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  account_id UUID NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
  related_account_id UUID NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
  status TEXT NOT NULL CHECK (status IN ('pending', 'accepted', 'blocked')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (account_id <> related_account_id)
);
CREATE UNIQUE INDEX IF NOT EXISTS uq_account_relationship_pair
  ON account_relationships (LEAST(account_id, related_account_id), GREATEST(account_id, related_account_id));
CREATE INDEX IF NOT EXISTS idx_account_relationships_owner_status
  ON account_relationships (account_id, status);

-- A lease is a short-lived ownership claim, not a record of every live frame.
CREATE TABLE IF NOT EXISTS character_session_leases (
  character_id UUID PRIMARY KEY REFERENCES characters(id) ON DELETE CASCADE,
  session_id UUID NOT NULL UNIQUE,
  region_id TEXT NOT NULL,
  server_id TEXT NOT NULL,
  lease_expires_at TIMESTAMPTZ NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_character_session_leases_expiry
  ON character_session_leases (lease_expires_at);
