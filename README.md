# AFTERFALL

> The world ended. Your story didn't.

AFTERFALL is planned as a persistent post-collapse PvPvE action RPG with first-person and third-person play, co-op expeditions, exploration, progression, and regional multiplayer worlds.

**Current status:** the repository contains a tested TypeScript/PostgreSQL/Redis backend foundation and an Unreal Engine 5.9 C++ project scaffold. It is not yet a playable game or a production backend.

## Current implementation
- Unreal Engine C++ project descriptor with game, editor, and dedicated-server targets.
- Base character movement defaults and a temporary V-key first-/third-person camera toggle.
- TypeScript / Node.js API gateway with validated environment configuration.
- PostgreSQL account/profile/audit schema and checksummed SQL migration runner.
- Transactional account registration and identity linking for already-verified provider identities.
- Redis-backed rate limiting and dependency readiness checks.
- Request IDs, structured logs, safe error responses, and graceful shutdown.
- Docker Compose local development.
- Architecture, API, networking, security, regional topology, and operations documentation.
- GitHub Actions backend CI and Unreal scaffold validation.

## Quick start (Windows PowerShell)
Requirements: Node.js 22+, npm, Docker Desktop.

From the repository root, preserve any existing .env file. Only create it if it does not already exist:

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
    npm.cmd run dev

The local .env must contain a private development database password matching the local Docker configuration. Never commit .env or reuse development credentials in production.

Health endpoints:
- http://localhost:4000/health/live
- http://localhost:4000/health/ready

## Unreal Engine 5.9 project
Open game/unreal/AFTERFALL.uproject with Unreal Engine 5.9. Associate it with the installed engine when prompted, generate project files, and build the AfterfallEditor target in Visual Studio 2022. Create a temporary test level with a PlayerStart to verify the starter character. The AfterfallServer target should also be compiled as a separate validation step.

The Unreal source is a starter scaffold only. It has not yet been compiled in Unreal Editor 5.9, and no finished level asset is committed. See game/unreal/README.md and docs/phase-1-foundation.md.

## Project structure
- backend/apps/api-gateway/ — initial HTTP API and migration command
- backend/packages/config/ — validated runtime configuration
- backend/packages/database/ — PostgreSQL pool, migration runner, identity services
- backend/packages/cache/ — Redis client
- backend/packages/contracts/ — shared request contracts
- database/migrations/ — ordered PostgreSQL schema migrations
- game/unreal/ — Unreal C++ project scaffold
- docs/ — architecture and engineering specifications
- infrastructure/ — local and future deployment guidance
- .github/workflows/ — automated backend and Unreal scaffold validation

## Architecture principles
1. Dedicated game servers own real-time gameplay authority.
2. Clients are untrusted; validate movement, combat, inventory, and progression server-side.
3. Keep global identity/profile data separate from regional simulation state.
4. Durable inventory/economy operations must be transactional, idempotent, and auditable.
5. Never place secrets in source control.
6. Supabase may support account-related services, metadata, and administration, never authoritative real-time simulation.

## Current limitations
The registration-intent endpoint is still a validation stub. Account creation and identity linking are internal services for trusted, already-verified provider identities; provider OAuth/console token verification and session issuance are not implemented. The Unreal project has not yet been compiled in Unreal Editor and has no finished levels, animations, combat, weapons, networking, matchmaking, persistence, or polished UI. There is no live multiplayer service, anti-cheat integration, cloud deployment, or console certification.

See docs/phase-1-checklist.md for the remaining work before the foundation can be considered production-ready.


## Native client — Godot 4.8

The first native playable client is being developed in [game/godot](game/godot/README.md). It is a local 600 × 600 m Frontier survival sandbox containing Ashen District and six additional settlements; the TypeScript + PostgreSQL backend remains engine-neutral. The Unreal scaffold and browser prototypes are retained as historical/parallel prototypes and are not the active native client target.
