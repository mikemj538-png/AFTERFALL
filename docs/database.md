# Database design — Phase 1

## Current implementation

PostgreSQL is the durable relational store for the initial account foundation.

Migrations are stored in `database/migrations` and applied in filename order by the backend migration runner.

- `001_initial.sql` — accounts, player profiles, and audit events.
- `002_account_identities.sql` — links an account to an external platform identity.
- `003_game_domain.sql` — persistent characters, world regions, classes, factions, item definitions, inventory, wallets and currency ledger, crafting recipes, missions, achievements, parties, account relationships, and session leases.

The migration runner:
- Acquires a PostgreSQL transaction-scoped advisory lock.
- Records each applied migration in `schema_migrations`.
- Stores a SHA-256 checksum and refuses to run if an already-applied migration file was changed.
- Applies each pending migration in a transaction.

## Identity-linking rules

- Provider subjects are opaque identifiers returned by a verified platform identity flow.
- A provider subject can belong to only one AFTERFALL account.
- An account can link one identity per supported provider.
- Platform access and refresh tokens are not stored in `account_identities`.
- The table is paired with `backend/packages/database/src/identity-service.ts`, which provides two internal operations for already-verified provider subjects:\n- `registerAccountFromVerifiedIdentity` creates the account, player profile, provider identity, and audit event in one transaction. It serializes callbacks for the same provider subject and makes repeated verified callbacks idempotent.\n- `linkExternalIdentity` links an additional provider to an existing account, locks the account row, enforces one identity per provider per account, prevents one provider subject from belonging to multiple accounts, and writes an audit event. Repeating the same link is idempotent.\n\nBoth operations must only be called by a trusted provider adapter after token verification. No OAuth/console adapter, token verification, session issuance, or public registration/linking endpoint is implemented yet.

## Rules

1. Schema changes are forward migrations; never edit an already-applied migration in a shared environment.
2. Use transactions for multi-row state changes.
3. Add unique constraints and foreign keys in the database, not only in application code.
4. Keep passwords, platform access tokens, and payment credentials out of ordinary profile tables.
5. Never allow game clients to connect directly to PostgreSQL.
6. Economy and inventory mutations must later be owned by authoritative backend services, protected by idempotency and audit records.

## Future separation

Global account/profile data belongs in the control plane. Regional simulation state, active sessions, AI state, and temporary world events belong to regional runtime systems and should not be written on every frame to the global database.

## Local migration

Start the repository's PostgreSQL and Redis services, then run this from the `backend` directory:

```powershell
npm run db:migrate
```

The runner applies pending migrations and safely skips migrations whose checksums already match. If a migration has already been applied and its file is later edited, the runner stops rather than silently changing history.

## Persistent game-domain schema

The game-domain models are defined in `backend/packages/database/src/models.ts`. Migration `003_game_domain.sql` adds the tables listed above and seeds the six world regions, four character classes, and four factions. Character names and slots, inventory slots, current faction membership, and active party membership are protected by database constraints and indexes.

Wallet writes must update `character_wallets` and insert the corresponding idempotent `currency_ledger` entry in one transaction. Inventory, crafting, mission rewards, and progression still require trusted server-side services; the schema does not make client-submitted changes authoritative. The `character_session_leases` table is a short-lived regional ownership lease, not a store for per-frame simulation data.

## Initial transactional services

- `character-service.ts` creates a character under an account-row lock, validates the selected class and starting region, initializes both wallets, and writes an audit event. It also lists and archives characters with an optimistic version check.
- `wallet-service.ts` applies signed currency changes under a row lock, rejects negative balances, writes an idempotent ledger entry in the same transaction, and audits the change.
- `inventory-service.ts` grants stack-aware inventory items atomically and equips compatible items while safely moving any replaced item back into inventory.

These are internal server-side services, not public routes. They must only be called after the caller has authenticated and authorized the account/character. Provider authentication, authorization middleware, and game-server integration remain separate work.
