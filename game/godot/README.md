# AFTERFALL — Godot client MVP

**Client target:** Godot 4.8, GDScript, GL Compatibility renderer.  
**Backend:** existing TypeScript API + PostgreSQL remain separate.  
**Scope:** local, single-player Ashen District field test. This is not yet online multiplayer or a production open world.

## Run

1. Install Godot 4.8 Standard from https://godotengine.org/download/.
2. Open `game/godot/project.godot` in Godot.
3. Press F5 or click Run Project.

No add-ons or paid plugins are required.

## Controls

- WASD: move
- Mouse: camera look
- Left Shift: sprint (uses stamina)
- C: crouch (slower, reduced infected detection)
- Space: jump
- E: interact with nearby cache
- I: open/close inventory
- Escape: close inventory or release/capture mouse
- R: start a new run after failure or extraction (clears local progress)

## Play loop

Recover three supply caches in the district, avoid infected, use medical supplies and reach the green extraction beacon. The west-side ruin has sourced wall modules, a walkable first-floor deck and a stair/ramp; the upper silhouette is not a complete explorable interior. Imported animated Kenney characters replace the old capsule visuals. They remain stylized prototypes, not final realistic survivor/infected meshes.

## MVP status

Implemented in this client scaffold:
- Third-person CharacterBody3D movement, camera, sprint, stamina and crouch.
- Infected proximity AI with patrol, detection, pursuit and contact damage.
- Interactable supply, medical and scrap pickups.
- Basic inventory panel and extraction objective.
- Textured modular streets, industrial buildings, props and vegetation; directional shadows, fog and sky.
- Solid world collision, swept camera, functioning capsule crouch and a walkable ruin deck.
- Condition/stamina bars, objective, nearby pickup prompt, inventory, extraction bearing/distance, and restart.
- Imported character animation clips for idle, walking, sprinting, crouching and other states.
- Local save compatibility with prior pickup IDs and a safe-position recovery for obsolete saved locations.
- Asset provenance manifest with exact source-file hashes and separate pending candidates.

Not implemented/verified:
- No network multiplayer or authoritative dedicated server connection.
- No account/session authentication.
- No persistence to PostgreSQL from the client.
- No weapon assets or combat feature in this intake.
- The original three Batch 01 candidates remain unimported. The new art uses 30 different sourced GLBs under CC0, plus their textures.
- No production-realistic character art, full interiors, navmesh pathfinding, audio or packaged release build. Infected still use the original proximity pursuit.

## Backend boundary

Do not connect the client directly to PostgreSQL. The client must call authenticated backend APIs. Runtime movement, infected simulation and hit validation belong on an authoritative regional game server when multiplayer is introduced. This local prototype deliberately does not pretend to provide that authority.

## Asset intake

See [assets/README.md](assets/README.md) and [assets/asset-manifest.json](assets/asset-manifest.json). Imported art is credited in [assets/kenney/README.md](assets/kenney/README.md); source files, licensing references and SHA-256 hashes are recorded separately from the unverified Batch 01 candidates.

## Validation

The GitHub workflow performs a headless Godot 4.8 import, runtime smoke launch, automated gameplay regression and rendered screenshot capture. Linux local regression (uses isolated save data):

```sh
godot --headless --editor --path game/godot --quit
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path game/godot --script res://scripts/test_gameplay.gd
```

The tests cover movement, sprint, crouch clearance, collision, staircase, pickup access, healing, scrap, extraction and persisted progress. They do not replace visual or gameplay-balance testing on your PC.
