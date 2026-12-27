# AFTERFALL — Godot client MVP

**Client target:** Godot 4.6, GDScript, GL Compatibility renderer.  
**Backend:** existing TypeScript API + PostgreSQL remain separate.  
**Scope:** local, single-player Ashen District field test. This is not yet online multiplayer or a production open world.

## Run

1. Install Godot 4.6 Standard from https://godotengine.org/download/.
2. Open `game/godot/project.godot` in Godot.
3. Press F6/F5 or click Run Project.

No add-ons or paid plugins are required.

## Controls

- WASD: move
- Mouse: camera look
- Left Shift: sprint (uses stamina)
- C: crouch (slower, reduced infected detection)
- Space: jump
- E: interact with nearby cache
- I: open/close inventory
- Escape: release/capture mouse

## Play loop

Recover three supply caches in the district, avoid infected, use medical supplies and reach the green extraction beacon. The ruin at the west side is currently a navigable greybox blockout. The current survivor and infected are greybox capsules, not final character models.

## MVP status

Implemented in this client scaffold:
- Third-person CharacterBody3D movement, camera, sprint, stamina and crouch.
- Infected proximity AI with patrol, detection, pursuit and contact damage.
- Interactable supply, medical and scrap pickups.
- Basic inventory panel and extraction objective.
- Greybox ruined multi-level POI layout and collision.
- Asset intake manifest with sourced candidates and explicit pending-validation status.

Not implemented/verified:
- No network multiplayer or authoritative dedicated server connection.
- No account/session authentication.
- No persistence to PostgreSQL from the client.
- No weapon assets or combat feature in this intake.
- No imported Batch 01 GLB files: build environment could not download the binaries. No fake or generated asset files were substituted.
- No production character art, animation retargeting, navmesh pathfinding, audio or packaged release build.

## Backend boundary

Do not connect the client directly to PostgreSQL. The client must call authenticated backend APIs. Runtime movement, infected simulation and hit validation belong on an authoritative regional game server when multiplayer is introduced. This local prototype deliberately does not pretend to provide that authority.

## Asset intake

See [assets/README.md](assets/README.md) and [assets/asset-manifest.json](assets/asset-manifest.json). Source-page license declarations are recorded as reported, not treated as a substitute for checking the license included with the downloaded files.

## Validation

The GitHub workflow performs a headless Godot project import and short runtime smoke launch. A successful CI run checks parsing/scene startup only; it does not establish visual quality or gameplay balance on your PC.
