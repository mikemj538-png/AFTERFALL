# AFTERFALL backend

The backend is currently a Phase 1 control-plane starter. It is not the real-time multiplayer simulation server.

## Requirements
- Node.js 20 or newer
- npm
- Docker Desktop (for local PostgreSQL and Redis)

## Local setup (PowerShell)
From the repository root:

```powershell
Copy-Item .env.example .env
docker compose up -d postgres redis
Set-Location backend
npm.cmd ci
npm.cmd run typecheck
npm.cmd run build
npm.cmd run dev
```

The API listens on `http://localhost:4000`. Check `GET /health`.

## Current routes
- `GET /health` — checks PostgreSQL and Redis.
- `POST /v1/identity/registration-intent` — validates a registration-intent payload only. It does not create an account or authenticate a player.

## Environment
The API loads the repository-root `.env` file when started from this directory. Never commit `.env`, credentials, access tokens, or production secrets.

## Engineering rules
- Keep gameplay authority on dedicated game servers.
- Treat client input as untrusted.
- Use migrations for schema changes.
- Add request validation and authorization before exposing new routes.
- Add integration tests before connecting persistent player/economy writes.
