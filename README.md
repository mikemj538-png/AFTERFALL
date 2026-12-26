# AFTERFALL

> The world ended. Your story didn't.

AFTERFALL is planned as a persistent post-collapse PvPvE action RPG with first-person and third-person play, co-op expeditions, exploration, progression, and regional multiplayer worlds.

**This repository currently contains the Phase 1 foundation only.** It is not a playable game, production backend, or deployed global service.

## Current technology foundation
- Unreal Engine 5 project bootstrap notes
- TypeScript / Node.js API gateway
- PostgreSQL account/profile/audit schema
- Checksummed SQL migration runner
- External platform identity schema, transactional verified-identity registration, and identity linking
- Redis dependency and health/readiness checks
- Docker Compose local development
- Architecture, API, networking, security, regional topology, and operations documentation
- GitHub Actions backend typecheck, build, and unit-test workflow

## Quick start (Windows PowerShell)
Requirements: Node.js 22+, npm, Docker Desktop.

From the repository root:

```powershell
Copy-Item .env.example .env
docker compose up -d postgres redis
Set-Location backend
npm.cmd ci
npm.cmd run db:migrate
npm.cmd run typecheck
npm.cmd run build
npm.cmd test
npm.cmd run dev
```

The local `.env` must contain a private development database password matching the local Docker configuration. Never commit `.env` or reuse development credentials in production.

Health endpoints:
- http://localhost:4000/health/live
- http://localhost:4000/health/ready

## Project structure
- `backend/apps/api-gateway/` — initial HTTP API and migration command
- `backend/packages/config/` — validated runtime configuration
- `backend/packages/database/` — PostgreSQL pool and migration runner
- `backend/packages/cache/` — Redis client
- `backend/packages/contracts/` — shared request contracts
- `database/migrations/` — ordered PostgreSQL schema migrations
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
The registration-intent endpoint is a validation stub, not real registration. Platform identity linking has a database schema but no provider login flow. There is no Unreal gameplay implementation, live multiplayer server, platform authentication, matchmaking, anti-cheat integration, cloud deployment, or console certification yet.

See [Phase 1 checklist](docs/phase-1-checklist.md) for what remains before this foundation can be considered production-ready.
