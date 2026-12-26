# Networking Architecture

- Unreal Engine dedicated servers own authoritative simulation.
- Use Unreal replication and relevancy/interest management for gameplay state.
- Keep high-frequency movement and combat traffic off the REST API.
- The client sends player intent; the server validates and simulates outcomes.
- Persist inventory, progression, and economy changes through authenticated server-to-backend calls.
- Use short-lived session credentials and rotate/revoke them.
- Design reconnect and server handoff as explicit state transitions.

Phase 1 defines boundaries only. Transport tuning, replication graphs, load tests, and regional server orchestration belong to later phases.
