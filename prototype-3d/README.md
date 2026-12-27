# AFTERFALL — 3D Survivor Field Test

A browser-playable third-person 3D prototype that follows the successful top-down field test. It uses procedural placeholder geometry and Three.js; it is not the final Unreal build or final character art.

## Run
Open `index.html` in a modern desktop browser with an internet connection. Three.js is loaded from jsDelivr.

## Controls
- WASD / arrow keys: move relative to camera
- Mouse: orbit camera (click and drag; pointer lock may activate after starting)
- Left Shift: sprint; stamina regenerates
- Space: jump
- E: collect a nearby supply crate
- Escape: release mouse capture

## Test loop
Explore the Ashen District, collect three supply crates, avoid infected that pursue the survivor, and reach the green extraction beacon.

## Scope and limitations
- The survivor and infected are procedural low-poly placeholders, not rigged character assets.
- The world is a small greybox-style test district, not the final open world.
- This is a solo local prototype. It has no online multiplayer, persistent backend, combat system, save system, or final animation/audio.
- This browser prototype does not replace the Unreal Engine project. Unreal compilation and packaged builds remain separately unverified.
