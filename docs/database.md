# Database design — Phase 1

## Current implementation
PostgreSQL is the durable relational store for the initial account foundation.

Migration: `database/migrations/001_initial.sql`

Tables:
- `accounts` — account identity record and lifecycle status.
- `player_profiles` — display name and preferred region, linked to an account.
- `audit_events` — append-oriented record of important administrative or account events.

## Rules
1. Schema changes are forward migrations; do not edit an already-applied migration in shared environments.
2. Use transactions for multi-row state changes.
3. Add unique constraints and foreign keys in the database, not only in application code.
4. Keep passwords, platform access tokens, and payment credentials out of ordinary profile tables.
5. Never allow game clients to connect directly to PostgreSQL.
6. Economy and inventory mutations must later be owned by authoritative backend services, protected by idempotency and audit records.

## Future separation
Global account/profile data belongs in the control plane. Regional simulation state, active sessions, AI state, and temporary world events belong to regional runtime systems and should not be written on every frame to the global database.

## Local migration
From PowerShell at the repository root:
```powershell
Get-Content .\database\migrations\001_initial.sql | docker compose exec -T postgres psql -U afterfall -d afterfall
```
Only apply a migration once per database unless it is designed to be safely repeatable.
