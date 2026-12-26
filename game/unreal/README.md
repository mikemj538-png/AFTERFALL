# AFTERFALL — Unreal Engine 5 game project

This directory now contains a C++ Unreal project scaffold, not just an architecture note.

## Included
- Game, Editor, and Dedicated Server target definitions.
- Runtime module and game-mode bootstrap.
- A reusable character base with movement defaults.
- Third-person camera boom and a V-key first-/third-person perspective toggle.
- Default game-mode configuration.

## Open the project
1. Install a supported Unreal Engine 5 release and Visual Studio with the C++ game development workload.
2. Open `AFTERFALL.uproject` and associate it with the installed Unreal Engine version if prompted.
3. Allow Unreal to generate project files and compile the C++ module.
4. Create a test level, set up a PlayerStart, and press Play.

## Current limitations
This is a source scaffold. It has not been compiled in Unreal Editor in this environment because no Unreal Engine installation is available here. The first-person camera is a functional starting point, not a finished animation/weapon camera. Input currently uses the V key as a temporary prototype binding.

No real combat, weapons, networking, matchmaking, persistence, anti-cheat, or production-ready dedicated-server flow is included yet. Those systems will be implemented and validated in later milestones.
