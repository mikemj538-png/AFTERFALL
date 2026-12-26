# Phase 1 completion checklist

This checklist separates implemented foundations from features that have actually been validated. A checked item means code or documentation exists; it does not automatically mean production readiness.

## Implemented foundation
- [x] Unreal Engine C++ project descriptor and runtime/editor/dedicated-server target scaffolding
- [x] Base character with movement defaults and first-/third-person camera toggle
- [x] Automated static validation for the Unreal project scaffold
- [x] TypeScript API gateway starter
- [x] PostgreSQL connection pool with bounded connection settings
- [x] Redis client and dependency readiness checks
- [x] Initial account/profile/audit schema
- [x] Checksummed, transaction-based migration runner with advisory locking
- [x] External platform identity-link schema (provider subject only; no tokens)
- [x] Transactional verified-identity account registration and identity-link services with idempotency, uniqueness enforcement, and audit events
- [x] Registration-intent contract and automated unit tests
- [x] Backend CI workflow (typecheck, build, unit tests, PostgreSQL/Redis/API integration tests)
- [x] Centralized Zod environment validation; injected host variables take precedence over local .env
- [x] Structured request logs, generated request IDs, and sensitive-header redaction
- [x] Liveness and readiness endpoints
- [x] Graceful shutdown for HTTP, PostgreSQL, and Redis
- [x] Redis-backed fixed-window rate limiting on registration-intent validation
- [x] Local Docker Compose dependencies
- [x] Architecture, networking, security, database, and operations notes
- [x] Environment template and secret-safe ignore rules

## Validation completed
- [x] GitHub Actions typecheck passed
- [x] GitHub Actions production build passed
- [x] GitHub Actions unit tests passed
- [x] GitHub Actions clean-PostgreSQL migration and integration test passed
- [x] GitHub Actions Redis rate-limit integration test passed
- [x] GitHub Actions API lifecycle test passed (liveness, readiness, validation, rate limit, 404, graceful shutdown)
- [ ] Run the new migration runner against the user's existing local database
- [ ] Open and compile the Unreal project in the installed Unreal Editor
- [x] Verify a clean database can apply every migration from zero in GitHub Actions
- [x] Add database-backed integration coverage for schema creation and platform identity uniqueness
- [x] Add identity-linking integration coverage for idempotency, conflict handling, and audit writes
- [x] Add account-registration integration coverage for idempotent provider callbacks, display-name conflicts, and audit writes

## Still required before calling Phase 1 production-ready
- [ ] Authentication provider integration and token verification
- [ ] Authorization policies and admin audit workflow
- [ ] Broader per-route rate limits, abuse monitoring, and production proxy trust configuration
- [ ] Metrics/tracing export and operational dashboards
- [ ] Secret manager and separate development/staging/production configuration
- [ ] Backup/restore drill and operational runbooks
- [ ] Deployment infrastructure and production health probes
- [ ] Threat model and independent security review
- [ ] Cross-platform identity provider decisions and integration tests

## Exit criteria
Phase 1 is complete only when contracts are reviewed, CI is green, migrations are repeatable in a clean environment, dependency failures are observable, and security controls have tests. A successful local health check alone is not a production-readiness claim.

## Persistent game-domain implementation
- [x] Add forward migration for world regions, character classes, factions, items, crafting, characters, stats, inventory, wallets, currency ledger, missions, achievements, parties, relationships, and session leases
- [x] Add TypeScript database record models
- [x] Expand PostgreSQL integration coverage for game-domain tables, seeded regions, character creation, and wallet constraints
- [ ] Confirm the new migration and integration suite pass in GitHub Actions
- [ ] Apply migration `003_game_domain.sql` to the user's local database
- [x] Implement transactional character creation/archive, inventory grants/equipment, and idempotent wallet mutation services
- [ ] Implement mission, faction, crafting, and party application services
