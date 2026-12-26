# Infrastructure

## Local development
The root `docker-compose.yml` starts PostgreSQL 16 and Redis 7 with persistent named volumes and health checks.

```powershell
docker compose up -d postgres redis
docker compose ps
docker compose logs -f postgres redis
```

Stop containers without deleting data:
```powershell
docker compose down
```

Do not use `docker compose down -v` unless you intentionally want to delete the local database/cache volumes.

## Planned production shape
- Regional dedicated game-server fleets.
- Separate global control-plane services.
- Managed PostgreSQL with backups and point-in-time recovery.
- Redis for ephemeral coordination/cache only; not the source of truth for durable inventory or currency.
- Centralized logs, metrics, traces, alerting, and incident procedures.
- Infrastructure-as-code and environment-specific secrets.

None of the production infrastructure above is provisioned by this starter repository.
