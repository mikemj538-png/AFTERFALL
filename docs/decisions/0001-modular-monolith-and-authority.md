# ADR 0001: Modular Backend and Authoritative Simulation

- **Status:** Accepted
- **Date:** 2026-12-26
- **Applies to:** AFTERFALL GDD v1.0, Phase 1 foundation

## Context

AFTERFALL targets a persistent cross-platform PvE/PvP/co-op world. Real-time movement, combat, AI, and world simulation have strict latency and trust requirements. Account, identity, profile, organization, inventory, economy, and live-operations workflows have different scaling and consistency needs.

Starting with many independently deployed services would add operational overhead before there is evidence that the team or workload needs it.

## Decision

1. Start the global backend as a **modular TypeScript application** with explicit domain boundaries.
2. Use PostgreSQL transactions and constraints for durable account, character, inventory, wallet, and economy state.
3. Use Redis for bounded ephemeral coordination and rate limiting, not as the durable source of truth.
4. Run real-time simulation on dedicated Unreal Engine servers in regional fleets.
5. Treat the client as untrusted. Clients submit intent; authoritative game servers validate and simulate outcomes.
6. Keep global HTTP APIs out of the high-frequency movement/combat path.
7. Supabase may support account-related services, metadata, and administration, but never replaces dedicated authoritative game servers.
8. Split backend modules into independently deployed services only when measured scaling, reliability, security, or ownership requirements justify the added operational cost.

## Consequences

**Benefits**
- Preserves a clear trust boundary between clients, game servers, and durable backend services.
- Keeps Phase 1 deployable and testable without premature microservice orchestration.
- Supports later regional scaling without moving real-time simulation into PostgreSQL or REST APIs.
- Makes durable economy and inventory mutations auditable and transactional.

**Trade-offs**
- The modular backend requires disciplined module ownership and dependency rules.
- Regional server orchestration, session handoff, matchmaking, and replication remain future implementation work.
- A dedicated-server target in the Unreal project is only build scaffolding until compiled, hosted, and tested.

## Phase boundaries

- **Phase 1:** Define and scaffold the boundaries.
- **Phase 2:** Build the single-player gameplay prototype and local world interactions.
- **Phase 3:** Implement authoritative replication, dedicated server sessions, matchmaking, and squads.
- **Phase 4+:** Expand regions, persistent world systems, and live operations.
