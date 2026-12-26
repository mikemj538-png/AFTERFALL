# Phase 1 checklist

## Repository and backend foundation
- [x] TypeScript API gateway scaffold
- [x] PostgreSQL and Redis local development services
- [x] Environment validation and structured logging
- [x] Health and readiness endpoints
- [x] Transactional account and verified identity-linking foundation
- [x] Checksummed database migration runner
- [x] Initial persistent game-domain schema (characters, inventory, economy ledger, factions, missions, achievements, parties, crafting, session leases)
- [x] Typed database record contracts for the persistent game-domain schema
- [ ] Provider OAuth / console identity adapters and secure session issuance
- [ ] Transactional character lifecycle and inventory services
- [ ] Transactional wallet / economy service with idempotent ledger writes
- [ ] Mission, faction, crafting, and party application services
- [ ] Authoritative Unreal dedicated-server integration
- [ ] Unreal project compiled and smoke-tested in UE 5.4+
- [ ] End-to-end multiplayer test with two clients

## Important boundary
The database schema is a foundation, not a complete online game. Live world simulation, physics, AI, and moment-to-moment gameplay must run on authoritative regional game servers. The checked-in Unreal scaffold has not yet been compiled in Unreal Editor.
