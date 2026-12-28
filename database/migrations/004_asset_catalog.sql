-- Engine-neutral visual asset catalog for client-side content references.
-- This stores metadata only; binary asset files live in the game client's asset pipeline.
CREATE TABLE IF NOT EXISTS visual_asset_catalog (
  asset_id TEXT PRIMARY KEY,
  category TEXT NOT NULL CHECK (category IN ('building', 'item', 'skin', 'prop', 'foliage')),
  backend_item_key TEXT,
  source_url TEXT NOT NULL,
  source_license TEXT NOT NULL,
  format TEXT NOT NULL CHECK (format IN ('glb', 'gltf', 'fbx', 'other')),
  source_metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
  validation_status TEXT NOT NULL DEFAULT 'sourced_not_downloaded'
    CHECK (validation_status IN ('sourced_not_downloaded', 'downloaded_unverified', 'imported', 'runtime_accepted', 'rejected')),
  file_sha256 CHAR(64),
  validated_engine_version TEXT,
  validation_notes TEXT NOT NULL DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

INSERT INTO visual_asset_catalog
  (asset_id, category, backend_item_key, source_url, source_license, format, source_metadata)
VALUES
  ('poi_ruin_block_a', 'building', 'poi_ruin_block_a',
   'https://tevy.dev/models/ruined-apartment-shell',
   'CC0-1.0 (reported by source; re-check included license)', 'glb',
   '{"trianglesByLod":[53748,18272,6300],"sourceVersion":"v2"}'::jsonb),
  ('itm_rig_backpack_02', 'item', 'itm_rig_backpack_02',
   'https://mint.gg/free-3d-models/military-tactical-backpack',
   'CC0-1.0 (reported by source; re-check included license)', 'glb',
   '{"triangles":19170,"meshes":1,"materials":1,"textures":3,"rigged":false}'::jsonb),
  ('inf_walker_base', 'skin', 'inf_walker_base',
   'https://polyyai.itch.io/3d-zombies-pack',
   'CC0-1.0 (reported by source; re-check included license)', 'glb',
   '{"triangleRange":[7300,19800],"skeletonBones":52,"animations":["Idle","Shamble","Drag","Reach","Attack"]}'::jsonb)
ON CONFLICT (asset_id) DO NOTHING;

-- The backpack is an inventory/equipment definition. It is not a visual binary.
INSERT INTO item_definitions
  (item_key, display_name, category, max_stack, is_tradeable, is_equippable, definition)
VALUES
  ('itm_rig_backpack_02', 'Tactical Survival Backpack', 'cosmetic', 1, TRUE, TRUE,
   '{"equipmentSlot":"backpack","assetId":"itm_rig_backpack_02"}'::jsonb)
ON CONFLICT (item_key) DO NOTHING;
