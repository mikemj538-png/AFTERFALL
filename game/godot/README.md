# AFTERFALL — Frontier sandbox

**Godot 4.8 / GDScript / Forward+ (Compatibility fallback)**. Original single-player survival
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
Authored collision forms solid exterior buildings and six open walk-in shelters;
most other buildings are exterior-only. MultiMesh batches group vegetation
in spatial chunks; distant infected stop movement and the Compatibility renderer remains available for modest PCs.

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

See [realistic asset installation and checklist](ASSET_PIPELINE.md).
The runtime uses the strict new external PBR slot registry. Run the free
starter installer to add the real sky, ground textures and selected props.
Unfilled slots display explicit missing-asset diagnostics, not stylized
vendor art. Some manual architecture and humanoid slots still need licensed,
validated source models. There is no finished multiplayer, connected backend,
full base building, navmesh AI, audio, weather system, or exported release yet.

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

## Field kit

Press **I** to open the field inventory. Nearby lists only reachable, visible
loot; select an item to collect it through the same persisted pickup system.
The backpack shows live quantities, authentic imported item thumbnails where
available, and item details. Select food or water and use the action button,
or press **1** / **2**. The center displays the actual imported survivor and
its fixed outfit. This is a stack inventory: removable gear, physical hands
slots, item dropping, and drag-and-drop packing are not implemented yet.
The inventory does not pause the live world. Press **I**, **Esc**, or Close to
return to play.

Character fitting now evaluates the actual rest-pose skinned vertices,
including inverse bind transforms, and normalizes to the existing 1.80 m
survivor and 1.75 m infected collision heights without replacing import
root transforms. Bounds are cached per model slot, not computed per frame.

## Native tactical HUD

The game now launches with the compact AFTERFALL tactical HUD directly in
Godot; no browser, webview, or plugin is required. The compass uses the
player view direction and the same north convention as the field map.
The four icon-only vitals read the existing survival simulation, with
short eased fill transitions and conditional status ticks. The lower-edge
item counts are connected to the existing ration/water inventory. The
objective and route remain visible in the upper left; inventory and map
still temporarily hide the main HUD.

Barlow Condensed is bundled with its SIL Open Font License (see
`assets/ui/fonts/OFL.txt`). SVG icons are original project artwork.
Frosted panels use a small screen-texture blur shader with 58% charcoal
tint. The equipment/ammo display is modular and hidden until supplied by
a real equipment system. No weapon, ammo or bleeding gameplay is added
or simulated by this presentation-only change.

## New terrain world

The optional imported AL-Studios wasteland terrain now opens a separate 4 × 4 km playable map automatically. If the converted heightfield and base color are already installed, pull the project and run F5; no new conversion is needed. The new map retains the existing player, survival controller, infected AI and HUD, relocates the seven sites, routes roads based on terrain relief and keeps a separate save. See `ASSET_PIPELINE.md` for the installer, original map fallback and licensing notes.

Headless checks with an installed test terrain and isolated user-data path:
```bash
XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://scripts/test_wasteland.gd
XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --script res://scripts/test_gameplay.gd -- --legacy-world
```
