# Operations Baseline

## Local development
Docker Compose provides PostgreSQL and Redis for local work.

## Production direction
Use managed PostgreSQL and Redis initially. Deploy stateless API workloads behind a managed load balancer. Dedicated game-server orchestration is a separate workload and must be designed for the selected cloud and Unreal server build.

## Observability
Every service should emit structured logs, request IDs, latency/error metrics, and traces. Alert on availability, database saturation, queue backlog, crash rate, and player-facing session failures.

## Recovery
Define RPO/RTO targets before launch, automate backups, and rehearse restoration. Do not treat a successful backup job as proof that recovery works.
