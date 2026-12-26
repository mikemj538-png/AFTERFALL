# AFTERFALL Backend

The backend is a TypeScript/Node.js service foundation for AFTERFALL.

## Requirements

- Node.js 22 or newer
- PostgreSQL 16 or newer
- Redis 7 or newer

## Local setup

1. Copy the repository-root `.env.example` to `.env`.
2. Set a private local database password in `.env`.
3. Start PostgreSQL and Redis with the repository Docker Compose configuration.
4. From this directory, run `npm ci`.
5. Run `npm run db:migrate` to apply pending SQL migrations.
6. Run `npm run typecheck`, `npm run build`, and `npm test`.
7. Start the API with `npm run dev`.

Never commit `.env` or production credentials. Hosted environments should inject secrets through their secret manager; the application does not overwrite injected environment variables with values from a local file.

## API endpoints

- `GET /health/live` — process liveness; does not depend on external services.
- `GET /health/ready` — readiness; checks PostgreSQL and Redis.
- `GET /health` — backwards-compatible readiness endpoint.
- `POST /v1/identity/registration-intent` — validates a proposed display name and preferred region. This is a contract-validation endpoint only; it does not create an account or authenticate a player.

## Runtime behavior

- JSON request bodies are limited to 256 KiB.
- Responses include a generated `X-Request-Id`.
- Logs are structured and redact authorization and cookie headers.
- SIGINT/SIGTERM trigger graceful HTTP and dependency shutdown.
- Unknown routes return a stable JSON 404 response.

## Current scope

This is an infrastructure and API foundation, not a complete player identity system. Account creation, platform identity linking, sessions, character lifecycle, and authoritative game-server integration must be implemented and tested before public use.
