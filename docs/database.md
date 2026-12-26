# Database design — persistent game foundation

## Current implementation

PostgreSQL is the durable relational store for global account data and player progression. Migrations live in `database/migrations` and are applied in filename order by the backend migration runner.

- `001_initial.sql` — accounts, player profiles, and audit events.
- `002_account_identities.sql` — verified external platform identity links.
- `003_game_domain.sql` — world-region and class catalogs, factions, item and mission definitions, characters, stats, inventory, wallets and currency ledger, faction memberships, mission/achievement progress, parties, account relationships, crafting recipes, and short-lived character session leases.

The migration runner uses a transaction-scoped advisory lock, records SHA-256 checksums, and refuses to silently run a changed version of an already-applied migration.

## Ownership boundaries

- The global control plane owns accounts, platform identity links, character slots and persistent progression.
- Regional authoritative game servers own live simulation, movement, AI state, physics, and transient encounter state.
- Session leases record which regional server currently owns a character. They are expiring coordination records, not frame-by-frame telemetry.
- Game clients must never connect directly to PostgreSQL. All mutations go through trusted backend services or authenticated authoritative game servers.

## Data integrity rules

- Character slots are unique per account; active character names are case-insensitively unique.
- Inventory and equipment slots are unique per character and container.
- A character can have only one current faction membership.
- A character can occupy only one party at a time.
- Wallet balances cannot be negative. Currency ledger entries require a unique idempotency key and must be written in the same transaction as the wallet balance update.
- Provider subjects remain opaque verified identifiers; provider access and refresh tokens are not stored in identity tables.
- Economy, inventory, crafting, mission completion, and trading operations must be implemented as transactional server-side services. The tables alone do not authorize client-side rewards or currency changes.

## Local migration

From the `backend` directory, with PostgreSQL available:

```powershell
npm.cmd run db:migrate
```

This applies only pending migrations. It does not modify existing migration files or delete player data.
