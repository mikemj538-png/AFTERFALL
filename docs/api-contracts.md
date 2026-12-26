# API contracts — Phase 1

## Boundary

The HTTP API gateway is a control-plane service. It handles account/profile-oriented requests and service discovery in later phases. It is not intended to carry high-frequency movement, aiming, hit, or world-state traffic.

## Health endpoints

- `GET /health/live` — process liveness only; returns HTTP 200 while the process is running.
- `GET /health/ready` — checks PostgreSQL and Redis; returns HTTP 200 when both respond and HTTP 503 otherwise.
- `GET /health` — backwards-compatible alias for readiness.

Readiness response shape:

```json
{
  "status": "ok",
  "service": "afterfall-api-gateway",
  "dependencies": { "postgres": "ok", "redis": "ok" },
  "timestamp": "ISO-8601 timestamp"
}
```

## POST /v1/identity/registration-intent

Accepts:

```json
{
  "displayName": "Player_01",
  "region": "sa-east"
}
```

Allowed regions: `sa-east`, `na-east`, `eu-west`, `ap-southeast`.

This endpoint validates the payload and returns HTTP 202. It is explicitly a contract stub: it does not register, authenticate, or persist an account.

Protection:
- Redis-backed atomic fixed-window limit: 8 requests per client IP per 60 seconds.
- A request over the limit returns HTTP 429 and a `Retry-After` header.
- If Redis is unavailable, the endpoint fails closed with HTTP 503.
- Client addresses are hashed before being used in Redis keys.

The API currently does not enable Express proxy trust. Before deployment behind a load balancer, configure trusted proxy addresses explicitly; do not blindly trust arbitrary `X-Forwarded-For` values.

## API conventions

- JSON request and response bodies; request bodies are limited to 256 KiB.
- Every response receives a generated `X-Request-Id`.
- Use stable machine-readable error codes.
- Never return stack traces, credentials, or internal connection strings.
- Add authentication and authorization before player-specific reads or writes.
- Use idempotency keys for operations that may be retried and can change durable state.
- Version breaking contracts under a new API version.

## Planned service boundaries

Identity, Player Profile, Region Discovery, Session/Matchmaking, Inventory, Missions, Social, Economy, Live Operations, and Administration. These are architecture boundaries, not currently implemented services.
