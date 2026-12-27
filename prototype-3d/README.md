# AFTERFALL — 3D Survivor Field Test

A browser-playable third-person 3D prototype that follows the successful top-down field test. It uses procedural placeholder geometry and Three.js; it is not the final Unreal build or final character art.

## Run
Open `index.html` in a modern desktop browser with an internet connection. Three.js is loaded from jsDelivr.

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
