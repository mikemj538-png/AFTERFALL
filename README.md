# AFTERFALL — Phase 1 Foundation

> The world ended. Your story didn't.

This repository is the **Phase 1 architecture foundation** for AFTERFALL. It is a starter implementation, not a production-ready global game backend. It establishes service boundaries, API contracts, local development infrastructure, database migrations, observability hooks, and CI.

## Stack
- Unreal Engine 5 client/game project placeholder (`game/unreal/`)
- TypeScript + Node.js backend API
- PostgreSQL for durable account/profile data
- Redis for ephemeral cache/session coordination
- Docker Compose for local dependencies
- OpenTelemetry-ready service instrumentation
- GitHub Actions CI

## Quick start
Requirements: Node.js 20+, npm, Docker Desktop.

```bash
cp .env.example .env
docker compose up -d postgres redis
cd backend
npm install
npm run dev
```

Health check: `GET http://localhost:4000/health`

## Repository map
- `game/unreal/` — Unreal project setup notes and module boundary placeholder
- `backend/apps/api-gateway/` — initial HTTP API
- `backend/packages/contracts/` — shared API contracts
- `database/migrations/` — initial PostgreSQL schema
- `infrastructure/` — local containers and operational notes
- `docs/` — architecture, networking, security, and regional design

## Important architecture rules
1. The dedicated game server is authoritative for moment-to-moment gameplay.
2. Never trust client-submitted inventory, currency, damage, position, or mission-completion outcomes.
3. The API gateway is a control-plane entry point; it is not the real-time gameplay transport.
4. Keep global identity/profile data separate from regional runtime world state.
5. All economy-changing operations must be validated, idempotent, and auditable.

## Not included yet
No Unreal gameplay, live multiplayer server, platform authentication SDKs, anti-cheat vendor integration, production secrets, cloud deployment, or platform certification is implemented in Phase 1.
