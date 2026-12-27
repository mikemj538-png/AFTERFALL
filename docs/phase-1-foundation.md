# AFTERFALL — Phase 1 Foundation

**GDD:** v1.0  
**Status:** Foundation scaffold exists; editor and local-environment validation remain open.  
**Scope:** Phase 1 only. This document does not pull Phase 2–7 gameplay systems forward.

## Phase 1 outcomes

| Area | Current implementation | Evidence / validation |
|---|---|---|
| Unreal project | C++ project descriptor, runtime/editor/server targets, character and game-mode scaffold | node game/unreal/scripts/validate-scaffold.mjs |
| Backend API | Express gateway, health/readiness, identity request contract | Backend CI |
| Persistence | PostgreSQL migrations, transaction-based migration runner, game-domain schema | Clean PostgreSQL CI integration tests |
| Cache | Redis client and rate-limit integration | Backend CI Redis service |
| Local infrastructure | Docker Compose for PostgreSQL and Redis | docker compose config and local health checks |
| Architecture | Global control plane separated from regional authoritative simulation | docs/architecture.md, docs/networking.md |
| Security | Parameterized database operations, validated contracts, rate limiting, request IDs, secret-safe configuration | Backend unit/integration CI |

## Unreal Engine setup (Windows)

The GDD target is **Unreal Engine 5.9**. The project descriptor intentionally leaves EngineAssociation empty: this value is machine-local and should be associated with the installed engine through the Unreal Project Browser rather than committing a developer-specific engine identifier.

Requirements:
- Unreal Engine 5.9 installed through the Epic Games Launcher or an approved source build.
- Visual Studio 2022 with the Game development with C++ workload and the Windows SDK.
- Git LFS only if future binary assets are added and tracked through LFS.

Steps:
1. Open game/unreal/AFTERFALL.uproject in Unreal Engine 5.9.
2. Associate the project with the installed engine when prompted.
3. Allow Unreal to generate Visual Studio project files.
4. Build the AfterfallEditor target in Development Editor / Win64.
5. Open or create a temporary test level, add a PlayerStart, and verify the project default game mode (configured in DefaultEngine.ini).
6. Press Play and verify movement plus the temporary V-key perspective toggle.
7. Build the AfterfallServer target in Development / Win64 to verify the dedicated-server target compiles. This is a compile check, not proof of a deployed server fleet.

Example commands from a Visual Studio Developer PowerShell (replace the engine path with the actual installation):

    $Engine = "C:\Program Files\Epic Games\UE_5.9"
    $Project = (Resolve-Path ".\game\unreal\AFTERFALL.uproject").Path
    & "$Engine\Engine\Build\BatchFiles\Build.bat" AfterfallEditor Win64 Development "-Project=$Project" -WaitMutex
    & "$Engine\Engine\Build\BatchFiles\Build.bat" AfterfallServer Win64 Development "-Project=$Project" -WaitMutex

Do not mark either build as passed until the commands complete successfully against the actual UE 5.9 installation.

## Backend setup (Windows PowerShell)

From the repository root:

    if (!(Test-Path .env)) { Copy-Item .env.example .env }
    docker compose config
    docker compose up -d postgres redis
    Set-Location backend
    npm.cmd ci
    npm.cmd run db:migrate
    npm.cmd run typecheck
    npm.cmd run build
    npm.cmd test
    npm.cmd run test:integration

Keep any existing local .env; never overwrite it as part of setup. The development database password must match the local Compose configuration. Do not commit credentials.

Health endpoints after starting the API:
- GET http://localhost:4000/health/live — process liveness.
- GET http://localhost:4000/health/ready — PostgreSQL and Redis readiness.

A readiness failure should be diagnosed at the dependency layer; it must not be hidden by changing the health endpoint to return success.

## Architecture guardrails

- Game clients are untrusted.
- A dedicated Unreal server owns real-time movement, combat, AI, and world simulation once Phase 3 networking is implemented.
- The TypeScript API is a global control-plane service, not a tick server or combat authority.
- PostgreSQL stores durable records; it does not simulate real-time multiplayer.
- Supabase may support account-related services, metadata, and administration only. It is not the authoritative game server.
- Inventory, currency, and progression writes must be server-validated, transactional, idempotent, and auditable.
- Start with modular boundaries in the existing backend; do not split into many microservices prematurely.

## Explicitly not delivered in Phase 1

- Finished Ashen City or any other production world region.
- Final character art, animation, weapon handling, combat, enemy AI, or mission gameplay.
- Replicated multiplayer movement/combat, matchmaking, squads, or session orchestration.
- Provider OAuth / console token verification and player session issuance.
- Production cloud deployment, anti-cheat, platform certification, or live-service operations.

These are not silently considered complete because scaffolding or schema tables exist. Gameplay prototype work belongs to Phase 2; network implementation belongs to Phase 3; region production belongs to Phase 4.

## Phase 1 exit gates

- [x] Architecture and trust boundaries documented.
- [x] Unreal C++ project and all three target definitions exist.
- [x] Automated static Unreal scaffold validation runs in GitHub Actions.
- [x] Backend typecheck, build, unit tests, PostgreSQL migrations, and integration tests pass in GitHub Actions at the inspected main commit.
- [ ] Build Editor target in Unreal Engine 5.9.
- [ ] Build Dedicated Server target in Unreal Engine 5.9.
- [ ] Open a test level and verify character spawn, movement, and perspective toggle.
- [ ] Run migrations and integration tests against the developer's local Docker services.
- [ ] Perform a documented backup and restore drill before production-readiness claims.

**Completion rule:** Phase 1 is a development foundation until the unchecked local Unreal and database gates are actually run. A green backend CI job is not an Unreal compile result and is not a production-readiness certification.
