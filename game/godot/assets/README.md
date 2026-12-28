# AFTERFALL asset intake (Godot client)

The district now imports authentic Kenney CC0 GLB models and their original textures from a pinned mirror. See [Kenney attribution and provenance](kenney/README.md) and the exact per-file hashes in [asset-manifest.json](asset-manifest.json). The following earlier Batch 01 candidates remain separate and unverified.

## MVP Batch 01 candidates

| Backend key | Candidate | Source | Page-reported license | Import status |
|---|---|---|---|---|
| poi_ruin_block_a | Ruined Apartment Shell, LOD0/1/2 | https://tevy.dev/models/ruined-apartment-shell | CC0 1.0 | Not downloaded; network retrieval failed in build environment |
| itm_rig_backpack_02 | Military Tactical Backpack | https://mint.gg/free-3d-models/military-tactical-backpack | CC0 1.0 | Not downloaded; network retrieval failed in build environment |
| inf_walker_base | 3D Zombies Pack | https://polyyai.itch.io/3d-zombies-pack | CC0 1.0 | Not downloaded; 75 MB itch.io ZIP requires download flow |

The source pages report CC0. Re-check the included license file and source page when downloading. Preserve the original archive and attribution/license record with the asset.

## Expected local paths

- `assets/models/poi_ruin_block_a_lod0.glb`
- `assets/models/itm_rig_backpack_02.glb`
- `assets/models/inf_walker_base.glb` (select one character from the pack)

Do not rename a different asset to these keys. The game uses backend item keys as stable identifiers, not as proof that an asset has been accepted.

## Validation gates

1. Confirm downloaded file hash and included license.
2. Import in Godot and check scale, orientation, materials and texture paths.
3. Building: inspect mesh split, LODs, floor/stair navigation and simplified collision.
4. Backpack: keep source mesh unchanged; test a uniform scale around 0.25–0.35 as a starting point, then fit to the final survivor rig. It is static and has no skeleton.
5. Infected: verify 52-bone hierarchy, bind pose, animation clips, root motion and retargeting before runtime use.
6. Record tested engine version, import settings, file hash and performance observations in the asset manifest.

The three Batch 01 backend-keyed candidates are still not runtime-accepted. The separate `runtime_art` section records the imported Kenney assets used by the current Godot scene.
