# AFTERFALL — realistic asset installation

This pass replaces the previous stylized runtime artwork. The older CC0 vendor
files remain in repository history and are **not loaded by the new art system**.
The exact playable 600 x 600 m world layout, road routes, saved positions,
collision, stairs, quests, survival systems and seven settlements remain intact.
A missing or rejected asset is displayed as a translucent orange diagnostic
box labelled `[MISSING_ASSET]`, not a substitute cartoon. Woodland boxes use
one label per chunk to avoid thousands of labels; actual tree collision remains.
Do not interpret diagnostics as the finished art.

## 1. Install the free starter art (Windows)

Close Godot, update your branch, then from the repository root run:

```powershell
cd D:\AFTERFALL-Godot
git pull --ff-only
powershell -NoProfile -ExecutionPolicy Bypass -File .\game\godot\install-realistic-assets.ps1
```

The installer downloads exact original Poly Haven CC0 files listed in
[`starter_downloads.json`](public/assets/starter_downloads.json), verifies
the publisher's MD5 checksums, preserves changed files, and includes all
glTF .bin and texture dependencies. It does not download executable programs
or modify gameplay. Use `-TerrainOnly` for the smaller sky/terrain pack.
See [Poly Haven's license](https://polyhaven.com/license). All downloads are
from the publisher; no generated or ripped game meshes. Re-run if interrupted.
Open Godot 4.8, wait for import, then F5. Assets are local and ignored by Git
until provenance and redistribution permission are reviewed.

## 2. Exact project folder structure

```text
game/godot/
  public/assets/
    asset_slots.json          # runtime slot registry
    starter_downloads.json    # pinned publisher URLs, sizes and checksums
    hdri/overcast.hdr
    textures/
      asphalt/{albedo.jpg,normal_gl.jpg,roughness.jpg}
      dirt/{albedo.jpg,normal_gl.jpg,roughness.jpg}
      mud/{albedo.jpg,normal_gl.jpg,roughness.jpg}
      dead_grass/{albedo.jpg,normal_gl.jpg,roughness.jpg}
    models/
      architecture/<slot>/scene.glb
      characters/{survivor,infected}/scene.glb
      vehicles/{sedan,van,truck}/scene.glb
      vegetation/<slot>/scene.glb
      props/<slot>/scene.glb
```

For every model use `scene.glb` (preferred), `scene.fbx` with imported PBR materials and animations, **or** `scene.gltf` plus its
original .bin and textures alongside it. Do not rename the referenced
dependencies. The registry specifies every exact slot. If both exist, GLB
wins; restart the game after changing assets. Keep asset-specific material
maps inside the GLB or its glTF dependency folder. For exports include the
JSON manifest via the Godot export preset's non-resource file filter.

### Priority 1 — real material and sky downloads (automatic)

| Destination | Free source | Files |
|---|---|---|
| hdri/overcast.hdr | [Mud Road (Pure Sky)](https://polyhaven.com/a/mud_road_puresky) | 2K HDR |
| textures/asphalt/ | [Worn Asphalt](https://polyhaven.com/a/worn_asphalt) | 1K JPG diffuse, GL normal, roughness |
| textures/dirt/ | [Stony Dirt Path](https://polyhaven.com/a/stony_dirt_path) | same 3 maps |
| textures/mud/ | [Mud Forest](https://polyhaven.com/a/mud_forest) | same 3 maps |
| textures/dead_grass/ | [Withered Grass](https://polyhaven.com/a/withered_grass) | same 3 maps |

Rename the publisher diffuse to `albedo.jpg`, OpenGL +Y normal to
`normal_gl.jpg`, roughness to `roughness.jpg`. All these ground materials are
dielectrics so metalness is exactly 0 rather than an unnecessary duplicate map.
Roads/asphalt, mud, dirt and withered grass blend in world space; texture
maps supply detail, not the old tinted texture. All four sets are required.

### Priority 2 — actual 1K PBR props/vegetation (automatic)

| Exact destination under models/ | Source (CC0) |
|---|---|
| `props/barrel/scene.gltf` | [Barrel 03](https://polyhaven.com/a/barrel_03) |
| `props/field_ration/scene.gltf` | [Long Life Food](https://polyhaven.com/a/long_life_food) |
| `props/water_bottle/scene.gltf` | [Plastic Bottle Gallon](https://polyhaven.com/a/plastic_bottle_gallon) |
| `props/loot_crate/scene.gltf` | [Old Military Crate](https://polyhaven.com/a/old_military_crate) |
| `props/road_barrier/scene.gltf` | [Concrete Road Barrier](https://polyhaven.com/a/concrete_road_barrier) |
| `props/street_lamp/scene.gltf` | [Street Lamp 01](https://polyhaven.com/a/street_lamp_01) |
| `props/tire/scene.gltf` | [Rusted Wheel Rim 01](https://polyhaven.com/a/rusted_wheel_rim_01) |
| `vegetation/grass/scene.gltf` | [Grass Medium 01](https://polyhaven.com/a/grass_medium_01) |
| `vegetation/rock_01/scene.gltf` | [Rock 07](https://polyhaven.com/a/rock_07) |
| `vegetation/rock_02/scene.gltf` | [Rock 09](https://polyhaven.com/a/rock_09) |
| `vegetation/scrub/scene.gltf` | [Wild Rooibos Bush](https://polyhaven.com/a/wild_rooibos_bush) |

| `props/utility_box_01/scene.gltf` | [Utility Box 01](https://polyhaven.com/a/utility_box_01) |
| `props/utility_box_02/scene.gltf` | [Utility Box 02](https://polyhaven.com/a/utility_box_02) |
| `props/power_box_01/scene.gltf` | [Power Box 01](https://polyhaven.com/a/power_box_01) |
| `props/portable_generator/scene.gltf` | [Portable Generator](https://polyhaven.com/a/portable_generator) |
| `props/water_manhole_cover/scene.gltf` | [Water Manhole Cover](https://polyhaven.com/a/water_manhole_cover) |

These five additional utility models use authentic 1K textures and cost about
12.5 MB of additional downloads. They are placed in Ashen District and
Briarfield at real-world scale. Optional details are skipped when not installed
rather than adding debug geometry or invisible collision.

### Submitted building candidates (reviewed 2026-12-27)

Sketchfab's public model metadata confirms the following status. The download
API requires credentials; the models themselves have **not** been imported.

| Listing | Download / license | Reported faces | Destination or disposition |
|---|---|---:|---|
| [Abandoned Shop](https://sketchfab.com/3d-models/game-ready-an-abandoned-shop-3ed9c268d44d40a8b91fc04351fdd606) · knjaq | Downloadable, Free Standard | 5,632 | `architecture/briarfield_shop/scene.glb` — first priority |
| [Modern House](https://sketchfab.com/3d-models/abandoned-modern-house-post-apocalyptic-d887d92f80994eb89d2ce77315ff0dab) | Not downloadable; no license shown in API | 53,921 | Skip |
| [Two Houses](https://sketchfab.com/3d-models/realistic-post-apocalyptic-houses-d22cafa813344973be0ae556abcd70ff) | Not downloadable | 40,636 | Skip |
| [Gas Station](https://sketchfab.com/3d-models/e9b2acd603b74d779e43be38b259afc7) | Not downloadable | 942,651 | Skip |
| [Warehouse Interior](https://sketchfab.com/3d-models/abandoned--warehouse----interior--scene-60bb7416774b414bbeecd27552753619) · HiQ3D | Downloadable, CC BY 4.0 | 993,364 | `architecture/ashen_warehouse_interior/scene.glb` — optimize first |
| [Warehouse Scan](https://sketchfab.com/3d-models/5d08f8ada82c4c6b855281781be7373f) | Not downloadable | 1,025,503 | Skip |
| [Ruined Building](https://sketchfab.com/3d-models/architectural-evolution-ruined-building-59e07941bab64d86a59d2e5f48a31837) · palperdrone | Downloadable, CC BY 4.0 | 1,486,047 | `architecture/ashen_ruined_landmark/scene.glb` — optimize first |
| [City Props Pack 2](https://sketchfab.com/3d-models/post-apocalyptic-city-props-pack-2-063660d472ea42ab9f2d6320765ddddd) | Not downloadable; no license shown in API | 4,541 | Skip |
| [Destroyed Suburban House](https://www.cgtrader.com/3d-models/exterior/house/destroyed-suburban-house) | Paid, AI-generated listing | — | Skip |

Keep raw Free Standard model files private; check original license conditions
before redistribution. CC BY 4.0 requires attribution, license information
and indication of modifications. The warehouse uploader credits [Aurélien
Martel's original](https://skfb.ly/QQuJ); retain both creator and uploader credits
if selected. Do not commit the raw building archives. These three new building
slots are staging destinations only, not live replacements. First obtain the
shop GLB/glTF archive with textures; check all PBR maps, physical dimensions,
doorways, and route collision before activating it. Heavy scans require
optimization, texture audit and simplified collision before inclusion.
Do not replace the existing playable ruin or shelter with a solid collision box.

### Priority 3 — required manual models (Briarfield/Ashen District)

The CC0 [Modular Chainlink Fence](https://polyhaven.com/a/modular_chainlink_fence)
imported as a real mesh, but the raw set did not match the 4 x 1.2 x 0.25 m
authored segment. Select and fit an actual segment before exporting it to
`models/architecture/fence/scene.glb`; it is intentionally not auto-installed.

These are **candidates**, not verified imports. Sketchfab listings show free downloadable CC Attribution assets; confirm exact license/version and author on download, retain credit, and inspect PBR maps and proportions before use. Do not use noncommercial, no-derivatives, game rips, or branded assets. Some scans lack normal/roughness maps and must be rejected or professionally baked from actual source geometry (not generated meshes). Character candidates supplied as FBX need the actual rig, embedded or linked textures, and usable locomotion clips before acceptance.

| Destination under models/ | Candidate / required geometry |
|---|---|
| `architecture/broken_wall/scene.glb` | Unfilled — locate a licensed original broken wall with required PBR maps |
| `architecture/concrete_column/scene.glb` | Unfilled — locate a licensed original concrete column with required PBR maps |
| `architecture/concrete_slab/scene.glb` | Unfilled — locate a licensed original concrete slab with required PBR maps |
| `architecture/concrete_wall/scene.glb` | Unfilled — locate a licensed original concrete wall with required PBR maps |
| `architecture/corrugated_roof/scene.glb` | Unfilled — locate a licensed original corrugated roof with required PBR maps |
| `architecture/corrugated_wall/scene.glb` | Unfilled — locate a licensed original corrugated wall with required PBR maps |
| `architecture/farmhouse/scene.glb` | [Candidate source](https://sketchfab.com/3d-models/abandoned-farm-house-a7e2881bd0e143a6aa768c75eae6aae8) |
| `architecture/farmhouse_02/scene.glb` | Unfilled — locate a licensed original farmhouse 02 with required PBR maps |
| `architecture/industrial_block/scene.glb` | [Candidate source](https://sketchfab.com/3d-models/abandoned-brick-building-4f5ce406ce4e42ee8c8713259818953e) |
| `architecture/industrial_tower/scene.glb` | [Candidate source](https://sketchfab.com/3d-models/old-apartment-building-a2a27bec2e364496b34ae399ee93cb67) |
| `architecture/rural_house/scene.glb` | Unfilled — locate a licensed original rural house with required PBR maps |
| `architecture/rural_ruin/scene.glb` | [Candidate source](https://sketchfab.com/3d-models/abandoned-barn-e6ccf88437b04bfa87143ea9f62f83a8) |
| `architecture/shelter_floor/scene.glb` | Unfilled — locate a licensed original shelter floor with required PBR maps |
| `architecture/stairs/scene.glb` | Unfilled — locate a licensed original stairs with required PBR maps |
| `architecture/warehouse/scene.glb` | [Candidate source](https://sketchfab.com/3d-models/abandoned-warehouse-698a34300af34095ac6593f348585daa) |
| `architecture/window_wall/scene.glb` | Unfilled — locate a licensed original window wall with required PBR maps |
| `characters/infected/scene.glb` | [Free Low Poly Zombie (Rigged)](https://sketchfab.com/3d-models/free-low-poly-zombie-rigged-ca7e773f9d4848179be7b22263967913) — unverified listing; owner-provided archive/license needed |
| `characters/survivor/scene.glb` | [FREE Survival Character](https://www.cgtrader.com/free-3d-models/character/man/survival-character) — listing, owner-provided FBX/texture archive needed |
| `props/bedroll/scene.glb` | Unfilled — locate a licensed original bedroll with required PBR maps |
| `props/dumpster/scene.glb` | Unfilled — locate a licensed original dumpster with required PBR maps |
| `props/firepit/scene.glb` | Unfilled — locate a licensed original firepit with required PBR maps |
| `props/firewood/scene.glb` | Unfilled — locate a licensed original firewood with required PBR maps |
| `props/scrap_wood/scene.glb` | Unfilled — locate a licensed original scrap wood with required PBR maps |
| `props/shipping_container/scene.glb` | [Candidate source](https://sketchfab.com/3d-models/post-apocalyptic-shipping-container-fa3e0b6d1b5d4756827ef06fd2c8516d) |
| `props/tent/scene.glb` | Unfilled — locate a licensed original tent with required PBR maps |
| `props/workbench/scene.glb` | Unfilled — locate a licensed original workbench with required PBR maps |
| `vegetation/pine_01/scene.glb` | [Candidate source](https://sketchfab.com/3d-models/spruce-trees-43b4157fe30245a88e07141ad39bec27) |
| `vegetation/pine_02/scene.glb` | [Candidate source](https://sketchfab.com/3d-models/spruce-trees-43b4157fe30245a88e07141ad39bec27) |
| `vegetation/tree_03/scene.glb` | [Candidate source](https://sketchfab.com/3d-models/spruce-trees-43b4157fe30245a88e07141ad39bec27) |
| `vehicles/sedan/scene.glb` | [Candidate source](https://sketchfab.com/3d-models/abandoned-generic-sedan-1-game-ready-6a2169dafc254f399387a679305bb1bf) |
| `vehicles/truck/scene.glb` | [Candidate source](https://sketchfab.com/3d-models/truck-old-one-3c15fa1056164a539dbc3332933d52c3) |
| `vehicles/van/scene.glb` | Unfilled — locate a licensed original van with required PBR maps |

Prioritize the three rural house slots and sedan for Briarfield, then the
warehouse/industrial blocks, concrete modules and truck/van for Ashen
District. The warehouse candidate is ~198k triangles; optimize to game-ready
LOD before using many copies. For conifers, select individual spruce meshes
from the linked CC-BY pack, preserve alpha cutouts, and use 1K textures.
The Poly Haven pine and fir meshes were deliberately excluded from automated
installation: their original glTF packages are roughly 914 MiB and 465 MiB each,
far too heavy for a dense forest on a GTX 1050 Ti.

## 3. Import contract

* GLB/glTF 2.0; metres; Y up in Godot; ground the pivot on the floor.
  Models are uniformly scaled to fit authored footprints, never squashed to
  fill them. Walkable modules must match their authored dimensions within
  12% (minimum tolerance 0.12 m), otherwise they display a missing marker.
* All surfaces: actual base color, normal and roughness maps; metallic map
  for metallic materials, scalar metallic 0 for dielectric surfaces.
  glTF packed ORM/ARM textures are accepted by native Godot import.
  Preserve alpha mask/cutout for foliage; no flat placeholder meshes.
* Character: 1.8 m, clothed human proportions, skeleton, root-facing +Z
  in the imported scene. AnimationPlayer with in-place `idle`, `walk`
  (required), `sprint`/run, crouch, jump, fall, die and attack as applicable.
  Export actual animations with the rig; no synthetic locomotion. If the
  import faces the wrong direction, correct the source orientation and re-export.
  A source scan can be rigged manually in Blender or using an approved
  animation library, e.g. [Adobe Mixamo's game-use FAQ](https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html).
  Mixamo source assets are not CC0; keep its raw files private and check terms.
* Collision is deliberately authored separately. Most exterior buildings
  remain solid, not enterable; open shelters and the ruin retain explicit
  walls, floors, entryways and stair-ramp collision. New meshes must be
  checked visually against those shapes before release. Full new building
  interiors require separately authored collision and navigation.
* Target before LOD: 1K textures for repeated props, 1–2K for hero objects,
  8–15k triangles per tree, 1–3k per shrub/grass clump, 10–30k per vehicle,
  20–40k per character. Optimize licensed originals, never substitute toys.
* Maintain a CREDITS.md beside any manual model including creator, original
  URL, verified license/version and modifications (e.g. conversion/baking).
  Do not redistribute unreviewed source assets.

## 4. Renderer and validation

Default: Godot Forward+ (Vulkan), ACES, desaturated color adjustment,
panoramic sky/reflections when HDRI installed, exponential height fog,
four directional shadow cascades with blended splits and soft filtering.
Directional/ambient intensity is time-of-day driven. No photorealism claim
until model integration and visual review. On a GTX 1050 Ti try the default
at 1280x720 first; if slow, select Compatibility in the editor's renderer
menu or launch with `--rendering-method gl_compatibility`. Compatibility
is lower fidelity (HDR/lighting and shadows differ); the asset pipeline
remains the same. GPU frame rates are not yet benchmarked.

```sh
godot --headless --editor --path game/godot --quit
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path game/godot --script res://scripts/test_gameplay.gd
```

The bare checkout is intentionally diagnostic. The GitHub regression
validates collision, movement, pickups, map, camp and saves. The preview
uses the Compatibility renderer for software-rendered CI; it is **not** a
Forward+ visual/performance certification.


## User-supplied characters

The Arberry CGTrader survivor listing is free and advertises FBX, Blender
and separate textures, but lists a Royalty Free (no AI) license. Do not
redistribute its raw files or assume permission for unrestricted use. The
original downloaded asset archive and applicable license are needed before
integration. The codersan itch.io candidate advertises only an albedo map;
it is not approved by the strict PBR contract as listed. NiloJoe's zombie
listing could not be verified; provide its original ZIP and license. Tag
pages and collections are discovery sources, not individual licensed assets.
The FreeStylized pack is not selected because the current direction is gritty
realism. Abandoned Construction is an interior HDRI, not outdoor sky.

Character slot names are `scene.glb`, `scene.gltf` or `scene.fbx`. For FBX
retain the source texture dependencies; import/assign the maps in Godot.
For independently exported animation FBX files, combine/retarget the
animations on the exact skeleton and export a single scene. Do not substitute
animations from unrelated skeletons without retargeting. Optional per-character
`yaw_degrees` and `animation_map` in asset_slots.json let the integrator
correct facing and name the exact AnimationPlayer clips (e.g. library/Walk).
No character has been marked approved or installed until that actual file
passes material, skeleton, Idle and Walk checks. Raw restricted-license
model assets remain local by default.

### Private character pack installation

The owner-supplied FBX and original texture archives can be installed as a
portable GLB at `public/assets/models/characters/survivor/scene.glb`.
The owner-supplied rigged infected is installed at
`public/assets/models/characters/infected/scene.glb`.
Extract the private pack at the repository root, close and reopen the Godot
project, and let Godot import both files before running. No Unreal installation
is needed. Do not commit the character binaries or redistribute them separately;
review the original licenses before shipping a public game.

The survivor uses recovered original colour, normal, and packed ORM textures;
texture dimensions are capped at 2048px. Hair, eyes and lashes retain their
original colour and normal maps with nonmetal scalar roughness, since no original
roughness maps were supplied for those surfaces. Only their exact material
names are allowlisted in the survivor slot. Brow roughness uses its original map.
Hair/brows/lashes use alpha cutout. The skin atlas in the supplied texture
archives is different from the FBX layout, so UV remapping is approximate;
original matching UDIMs would allow a more precise result.
The untextured hidden mouth interior is omitted; there is no facial animation.
The supplied infected retains its original mesh, rig and PBR maps.

Animation clips are retargeted onto the original skeletons from Quaternius'
[Universal Animation Library](https://quaternius.com/packs/universalanimationlibrary.html)
(CC0). The source reference mannequin is not included. Movement remains
controlled by Godot, with horizontal root motion removed. The survivor includes
idle, walk, sprint, crouch, jump, fall and die; the infected includes idle, walk,
attack-melee-right and die. Original high-detail survivor geometry is preserved
to avoid damaging skin weights; further optimization and visual animation
polish may be needed on lower-end hardware.

## Optional: AL-Studios Large Scale wasteland terrain

The supplied [CGTrader listing #4062305](https://www.cgtrader.com/free-3d-models/exterior/cityscape/large-scale-wasteland-terrain) offers 8K TIFF maps under its Royalty Free License (no AI). Keep all original and converted asset files local and retain the author's license. Conversion is deterministic image processing on your own computer, not AI generation. The listing does not specify physical dimensions. The new default imported world uses an authored 4 km width and 280 m relief scaled from the original elevation data. The converted manifest retains its legacy 600 m/24 m values for backward compatibility; the 4 km world independently uses the normalized U16 samples.

Close Godot first. In PowerShell:

```powershell
cd D:\AFTERFALL-Godot
git pull --ff-only
powershell -NoProfile -ExecutionPolicy Bypass -File .\game\godot\install-wasteland-terrain.ps1 -Source 'D:\terrrain'
```

Python 3.10+ is required, and first-time setup installs NumPy, Pillow, tifffile and imagecodecs in an ignored local virtual environment. Put the unpacked original Height/Hieght Map.tif and Base Color.tif in the source folder (nested subfolders are supported). No need to upload or read the 768 MB normal/darker-color maps. The published normal is world-space, so the mesh uses elevation-derived normals and existing tangent-space PBR detail. Keep enough free disk space for TIFF decoding (several GB recommended).

The converter validates dimensions, converts height to 513 x 513 little-endian U16 and 16-bit PNG, writes a 4K base-color JPEG (or use `-ColorSize 2048`), and writes provenance/scale metadata. Original TIFFs are never modified. Reopen Godot and let it import the JPEG. Install the CC0 terrain material package too if necessary. The runtime automatically chooses the new 4 km world when the local pack is complete. If you already ran the converter, **do not reconvert**: pull the branch and press F5. The new map uses 64 independent 500 m terrain chunks, 131,072 triangles and matching static mesh collision, source-derived normals and actual macro color. The seven settlements choose locally low-relief terrain within their respective geographic regions. Small 62 m grade pads blend out within 105 m; the mountains and valleys outside are retained. A slope-weighted A* graph connects settlement regions via terrain-following road textures, not engineered graded roadways. Three recovery caches, regional survival loot, player spawn, extraction, infected placement and field map use the new layout. Optional scenery instantiates only if real PBR art is installed; missing architecture stays in the diagnostic log rather than displaying large orange blocks or adding invisible collision. The new map uses a separate save file; the existing legacy save remains untouched.

If the local pack is absent or invalid, the earlier 600 m terrain continues to load. To play the old map while retaining installed assets, launch Godot with user argument `-- --legacy-world` (e.g. from a terminal using the Godot executable). To reinstall or revert, close Godot and move `game/godot/public/assets/textures/wasteland` outside the project (back it up). Neither automated tests nor GitHub contain the user's real TIFF or converted asset. Physical placement, actual visual appearance, performance and roadway slope remain subject to review on the user's PC.
