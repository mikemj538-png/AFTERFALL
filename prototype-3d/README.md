# AFTERFALL — 3D Survivor Field Test

A browser-playable third-person 3D prototype that follows the successful top-down field test. It uses Three.js, procedural fallback geometry, and selected externally hosted CC0 GLB assets; it is not the final Unreal build or final character art.

## Run
Open `index.html` in a modern desktop browser with an internet connection. Three.js and selected CC0 models are loaded from their CDNs. If a model CDN is unavailable, the prototype keeps its procedural fallback geometry.

## Controls
- WASD / arrow keys: move relative to camera
- Mouse: orbit camera (click and drag; pointer lock may activate after starting)
- Left Shift: sprint; stamina regenerates
- Space: jump
- E: collect nearby supplies or craft at the workbench
- I: open / close the field inventory and loadout
- Q: use a medical kit
- Escape: release mouse capture or close inventory

## Test loop
Explore the Ashen District, collect three supply crates, avoid infected that pursue the survivor, and reach the green extraction beacon.

## Scope and limitations
- The survivor and infected are procedural low-poly placeholders, not rigged character assets.
- The world is a small greybox-style test district, not the final open world.
- This is a solo local prototype. It has no online multiplayer, persistent backend, combat system, save system, or final animation/audio.
- This browser prototype does not replace the Unreal Engine project. Unreal compilation and packaged builds remain separately unverified.

## Latest field-test improvements

- Survivor proxy now has layered field clothing, straps, backpack, headgear, boots and simple limb swing while moving.
- Infected proxies have varied silhouettes and simple idle motion.
- Infected AI now has patrol, detection, pursuit and return-to-area/search states. Sprinting increases detection distance; the HUD reports quiet, nearby or hunting threat status.
- Ambient ash particles and a flickering extraction beacon improve atmosphere.
- These are still procedural prototype assets and lightweight behavior logic, not final photorealistic models, motion-captured animation, navigation-mesh AI or production VFX.

## Scavenging and field supplies

The district now contains optional scrap and medical pickups in addition to the three mission supply crates.

- Press **E** near a pickup to scavenge it.
- Scrap is tracked in the field inventory.
- Medical supplies are tracked separately; press **Q** to use one and restore up to 35 condition points.
- The HUD displays scrap and medical counts.
- Pickups respawn when a new run starts.

These are prototype survival-loop systems. Scrap is currently a tracked resource only; crafting and persistent storage are not implemented.

## Field crafting

A workbench is now placed in the district. Approach it and press **E** to craft one medical kit for **4 scrap**. The HUD shows current scrap and medical supplies; the interaction prompt displays the cost when nearby. Crafting is local to the current run and is not saved between sessions.


## Field inventory and loadout

Press **I** during a run to open the field inventory. It updates live as supply crates, scrap and medical kits are collected or crafted. The panel groups mission supplies, resources, medical items and currently equipped survivor gear (outerwear, backpack, footwear and headgear). Press **I**, **Escape**, or the close control to return to the district.

The loadout entries describe the current visual starter kit; they are not yet lootable equipment, stat modifiers or persistent character progression. Inventory contents reset when a new run begins.


## Lootable equipment

Four gear caches are placed around the district. Approach a cache and press **E** to recover its item, then open **I** and use the **EQUIP** control in the matching equipment slot.

- Reinforced jacket: reduces incoming contact damage.
- Protective helmet: further reduces incoming contact damage.
- Trail boots: reduces sprint stamina use.
- Utility pack: improves stamina recovery.

Gear is reset with each new run. The current effects are lightweight prototype modifiers, not a final RPG stat or durability system.


## Imported free 3D assets

The prototype now loads two CC0 model sources at runtime:
- **Zombie Quarantine Streets** — a modular checkpoint/safehouse scene from 3DAssets.dev, CC0 1.0. The imported scene is placed in the outer district as a new landmark. Source: https://3dassets.dev/packs/zombie-quarantine-streets
- **Character Zombie** — Kenney's Graveyard Kit zombie, served as a GLB by Verdagris, CC0 1.0. It replaces the temporary infected meshes when the model loads; the infected movement logic remains prototype AI. Source: https://3d.verdagris.com/assets/character-zombie

These models are loaded remotely for this browser test and are not yet vendored into the Unreal project. A network/CDN failure leaves the procedural fallback in place. The imported zombie's animation is selected from the model's available clips; final retargeted locomotion and combat animation are still pending.

The survivor equipment update now changes visible meshes when you equip it: reinforced outerwear adds armor plates, the helmet replaces the cap, the utility pack adds a larger pack, and trail boots use a distinct boot mesh. These are visible prototype attachments, not final fitted character clothing.

Asset policy: use assets with a clear reusable licence (prefer CC0/public-domain), keep source/licence records, and check model scale, rig, texture quality and runtime compatibility before adoption. Additional survivor, clothing, backpack, medical-prop, street and building assets will be integrated in stages rather than treating every downloaded model as production-ready.


## Infected facing and movement correction

The imported zombie model's local forward axis is aligned with the survivor-facing direction before the infected AI applies its heading. This removes the previous 180-degree offset that made infected appear to walk backwards. The loader now prefers a walk animation clip over an idle clip when the model provides both. Procedural infected remain the fallback if the model cannot load.


## Stealth movement

Press **C** to crouch or stand. Crouching visibly lowers the survivor, reduces movement speed, and cuts the infected's detection radius from 13 to 5.5 metres. Sprinting is disabled while crouched; sprinting while standing creates noise and increases the detection radius to 23 metres. This is a simple prototype hearing/awareness model, not full stealth perception or line-of-sight AI.


## Enterable clinic landmark

An abandoned clinic has been added to the north side of the district. It has a walk-through entrance, collision-aware exterior walls, a simple interior layout, examination furniture, supply cabinets and an interior light. A medical-supply cache can be scavenged inside. This is a first greybox building interior; it is not a finished modular building kit.
