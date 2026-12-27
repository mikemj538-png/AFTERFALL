# AFTERFALL — Unreal Engine 5.9 project

This directory contains the Phase 1 C++ project scaffold for AFTERFALL. The GDD target is Unreal Engine **5.9**. Static CI validation checks the project structure and key source contracts; it does not compile Unreal C++.

## Included
- Game, Editor, and Dedicated Server target definitions.
- Runtime module and game-mode bootstrap.
- Reusable survivor character base with WASD movement, mouse look, jump, sprint, and camera switching.
- Temporary visible low-poly survivor proxy assembled from Unreal engine primitive meshes; replaceable with a rigged character asset later.
- Default input mappings for keyboard and mouse.
- Third-person camera boom and a temporary V-key first-/third-person perspective toggle.
- Default game-mode configuration.

## Open and build on Windows
1. Install Unreal Engine 5.9.
2. Install Visual Studio 2022 with the Game development with C++ workload and Windows SDK.
3. Open AFTERFALL.uproject and associate it with the installed engine if prompted. EngineAssociation is intentionally empty because it is machine-specific.
4. Allow Unreal to generate project files.
5. Build AfterfallEditor for Win64 / Development Editor.
6. Open or create a temporary test level, add a PlayerStart, and press Play.
7. Verify movement and the V-key perspective toggle.
8. Build AfterfallServer for Win64 / Development to validate the server target compiles.

Example Developer PowerShell commands (adjust $Engine to your UE 5.9 installation):

    $Engine = "C:\Program Files\Epic Games\UE_5.9"
    $Project = (Resolve-Path ".\game\unreal\AFTERFALL.uproject").Path
    & "$Engine\Engine\Build\BatchFiles\Build.bat" AfterfallEditor Win64 Development "-Project=$Project" -WaitMutex
    & "$Engine\Engine\Build\BatchFiles\Build.bat" AfterfallServer Win64 Development "-Project=$Project" -WaitMutex

## Current limitations
- This is a source scaffold; it has not yet been compiled in Unreal Editor 5.9.
- No finished .umap level asset is committed yet. A temporary test level must be created in the editor.
- The first-person camera is a functional starting point, not a finished animation/weapon camera.
- Input mappings are prototype defaults in Config/DefaultInput.ini; production Enhanced Input mapping, rebinding, animation and accessibility work remain later tasks.
- The visible survivor is a static primitive proxy, not a rigged/animated production character.
- No real combat, weapons, enemy AI, replicated multiplayer, matchmaking, persistence, anti-cheat, or production dedicated-server deployment is included yet.

See docs/phase-1-foundation.md and docs/phase-1-checklist.md for the phase gates and validation procedure.
