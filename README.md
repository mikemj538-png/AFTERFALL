# AFTERFALL

> The world ended. Your story didn't.

AFTERFALL is planned as a persistent post-collapse PvPvE action RPG with first-person and third-person play, co-op expeditions, exploration, progression, and regional multiplayer worlds.

**This repository currently contains the Phase 1 foundation only.** It is not a playable game, production backend, or deployed global service.

## Current technology foundation
- Unreal Engine 5 project placeholder and setup notes
- TypeScript / Node.js API gateway
- PostgreSQL account/profile schema
- Redis dependency and health check
- Docker Compose local development
- Architecture, API, networking, security, regional topology, and operations documentation
- GitHub Actions backend typecheck/build workflow

## Quick start (Windows PowerShell)
Requirements: Node.js 20+, npm, Docker Desktop.

```powershell
Copy-Item .env.example .env
docker compose up -d postgres redis
Set-Location backend
npm.cmd ci
npm.cmd run typecheck
npm.cmd run build
npm.cmd run dev
```

Health endpoint: http://localhost:4000/health

## Project structure
- `backend/apps/api-gateway/` — initial HTTP API
- `backend/packages/` — database, cache, and shared contracts
- `database/migrations/` — PostgreSQL schema migrations
- `game/unreal/` — Unreal project bootstrap notes
- `docs/` — architecture and engineering specifications
- `infrastructure/` — local and future deployment guidance
- `.github/workflows/` — automated backend validation

## Architecture principles
1. Dedicated game servers own real-time gameplay authority.
2. Clients are untrusted; validate movement, combat outcomes, inventory, and progression server-side.
3. Keep global identity/profile data separate from regional simulation state.
4. Durable inventory/economy operations must be transactional, idempotent, and auditable.
5. Do not place secrets in source control.

## Current limitations
The registration-intent endpoint is a validation stub, not real registration. There is no Unreal gameplay implementation, live multiplayer server, platform authentication, matchmaking, anti-cheat integration, cloud deployment, or console certification yet.

See [Phase 1 checklist](docs/phase-1-checklist.md) for what remains before this foundation can be considered production-ready.
