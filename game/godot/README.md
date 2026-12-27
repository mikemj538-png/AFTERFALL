# AFTERFALL — Frontier sandbox

**Godot 4.8 / GDScript / GL Compatibility**. Original single-player survival
sandbox, not a clone of another game. The separate TypeScript/PostgreSQL
backend is unchanged and is not connected to this local client.

## Run

Open `game/godot/project.godot` using Godot 4.8 Standard, wait for assets to
import, and press F5. No add-ons or paid plugins required.

## Controls

| Key | Action |
|---|---|
| WASD / mouse | Move / look |
| Left Shift / C / Space | Sprint / crouch / jump |
| E | Collect nearby loot |
| I | Field inventory |
| 1 / 2 | Consume a ration / drink water |
| V | First-person / third-person camera |
| M | Field map |
| B | Pitch one camp (requires 2 wood and 1 scrap, clear natural ground) |
| H | Rest at your camp (cooldown; not when infected are nearby) |
| Escape | Close inventory/map or release/capture mouse |
| R | New run after failure or extraction (clears local progress) |

## Frontier region

The world expands from the 120 × 130 m district to a contiguous **600 × 600 m**
region (360,000 m², about 23× the previous playable surface). The original
Ashen District, cache coordinates, stairway and extraction are preserved.
Six new named locations connect through a road network: North Relay,
Pinewatch, Ironhaven Depot, Briarfield, East Junction and South Refuge.
The terrain has rolling hills, woodland, rocks, grass and open roads.
Imported assets form solid exterior buildings and six open walk-in shelters;
most other buildings are exterior-only. MultiMesh batches group vegetation
in spatial chunks; distant infected stop movement and the renderer remains
GL Compatibility for modest PCs.

## Survival

Recover the original three supply caches and extract, or remain and explore.
There are 33 additional loot points containing rations, water, wood and scrap
in addition to the five original pickups. Energy and hydration drain as
gameplay meters; consuming stocks restores them. Build one persistent camp
from salvaged resources, then rest there when safe. The map charts all seven
locations, roads, visited settlements, player heading and camp position.
Daylight cycles over 30 real minutes. There are 22 infected using line-of-sight,
noise-aware pursuit, local obstacle steering and wandering, not full navmesh AI.
Local saves use backward-compatible defaults and record survival resources,
visited regions, time, camp, pickups and the player's location. The client
autosaves and saves at key interactions.

## Art and limitations

See [asset provenance](assets/kenney/README.md) and
[asset manifest](assets/asset-manifest.json). All imported props/characters are
original CC0 Kenney GLB files copied from a pinned mirror, not generated or
extracted from another game. Terrain is original procedural level geometry.
The art is still low-poly/stylized, not final realistic production character
or environmental art. There is no fully editable base-building, combat
equipment, multiplayer/account login, connected backend, navmesh AI, audio,
weather system, final interior set or console/exported release yet. No
photorealism or performance target on specific hardware is claimed.

## Validation

```sh
godot --headless --editor --path game/godot --quit
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path game/godot --script res://scripts/test_gameplay.gd
```

GitHub Actions imports and launches the project, runs the isolated regression
suite and captures actual rendered gameplay/map previews using a display.
Tests cover the original loop and the new world boundary, loot, camera,
survival, camp and saved distant player position. They are not a substitute
for gameplay/visual balancing on hardware.
