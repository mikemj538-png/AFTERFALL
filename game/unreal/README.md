# AFTERFALL — Unreal Engine 5.9 project

This directory contains the Phase 1 C++ project scaffold and first-playable Unreal prototype foundation for AFTERFALL. A separate browser field test lives in `prototype-web/` for quick survival-loop testing. The GDD target is Unreal Engine **5.9**. Static CI validation checks project structure and source contracts; it does not compile Unreal C++.

## Included
- Game, Editor, and Dedicated Server target definitions.
- Runtime module and game-mode bootstrap.
- Automatic use of Unreal's built-in Entry map; no hand-authored level asset is required for the prototype startup.
- Runtime-created PlayerStart, survivor pawn and test district, so the first test does not require manually placing actors in the editor.
- Reusable survivor character with WASD movement, mouse look, jump, sprint, and V-key camera switching.
- Temporary visible low-poly survivor proxy assembled from Unreal engine primitive meshes; replaceable with a rigged character asset later.
- On-screen prototype HUD showing survivor health, objective and a simple center reticle.
- Procedurally assembled compact ruined-city greybox district with roads, building masses, broken walls, rubble, lighting and cover.
- One simple infected test NPC that pursues the survivor and applies damage at close range; survivor health is tracked in C++.
- Default keyboard and mouse input mappings.

## Build and launch on Windows
1. Install Unreal Engine 5.9.
2. Install Visual Studio 2022 with the Game development with C++ workload and Windows SDK.
3. Open `AFTERFALL.uproject` once to allow Unreal to generate project files and associate the installed engine. EngineAssociation is intentionally empty because it is machine-specific.
4. Build and launch using the command line below. The editor is used as a runtime host; no manual level editing or actor placement is required.

Example PowerShell commands (adjust `$Engine` to your UE 5.9 installation and run from the repository root):

    $Engine = "C:\Program Files\Epic Games\UE_5.9"
    $Project = (Resolve-Path ".\game\unreal\AFTERFALL.uproject").Path
    & "$Engine\Engine\Build\BatchFiles\Build.bat" AfterfallEditor Win64 Development "-Project=$Project" -WaitMutex
    & "$Engine\Engine\Binaries\Win64\UnrealEditor.exe" "$Project" -game -log

For a standalone Windows build, use Unreal's BuildCookRun packaging pipeline after the editor target compiles. The project has a Game Default Map configured to the engine's built-in Entry map.

## Prototype controls
- W / A / S / D — move
- Mouse — look
- Space — jump
- Left Shift — sprint
- V — switch first-/third-person camera

## Current limitations
- This source has not yet been compiled or launched in Unreal Engine 5.9; a real engine build and playtest are still required.
- The current survivor is a static primitive proxy, not a rigged/animated production character.
- The HUD is a minimal prototype overlay.
- The infected uses simple direct movement, not navigation meshes, pathfinding, animation, perception or behavior trees.
- The prototype encounter is PvE-only. Replicated multiplayer, matchmaking, persistence, anti-cheat and production dedicated-server deployment are not implemented.
- No final art, audio, mission progression, inventory, crafting or save system is included yet.

See `docs/phase-1-foundation.md` and `docs/phase-1-checklist.md` for the phase gates and validation procedure.
