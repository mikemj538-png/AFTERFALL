# Unreal Engine project boundary

Create the Unreal Engine 5 project here using the current supported UE5 release and a C++ project template.

Recommended initial modules:
- `AfterfallCore` — shared game types and configuration
- `AfterfallNetwork` — session and replication boundaries
- `AfterfallPlayer` — player controller/character framework (Phase 2)
- `AfterfallWorld` — world and region abstractions

Do not place backend credentials in Unreal configuration. The game client communicates only with public API endpoints and authenticated session services. Dedicated server builds must be separately configured and treated as authoritative.
