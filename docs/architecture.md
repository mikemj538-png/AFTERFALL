# AFTERFALL System Architecture

## Design goal
A cross-platform PvPvE persistent-world game needs two distinct planes:

- **Global control plane:** accounts, identity links, player profile, region discovery, parties, organizations, configuration, moderation, and live-ops control.
- **Regional data plane:** dedicated game-server fleets, active world instances, session state, NPC simulation, and regional event state.

The global plane must not sit in the real-time movement/combat path.

## Trust boundaries
- Game clients are untrusted.
- Dedicated game servers are authoritative for gameplay simulation.
- Backend services validate durable player actions and own persistent records.
- Admin actions require role-based access, audit trails, and strong authentication.
- Secrets are server-side only.

## Service ownership
| Domain | Owner | Persistence |
|---|---|---|
| Account identity | Identity service | Global PostgreSQL |
| Player profile | Player service | Global PostgreSQL |
| Session allocation | Session service | Redis + durable session records |
| Active world simulation | Regional game server | Regional runtime state |
| Inventory | Inventory service | Transactional PostgreSQL |
| Economy/trading | Economy service | Transactional PostgreSQL + audit |
| Social/organizations | Social service | Global PostgreSQL |
| Missions | Mission service + game server | Durable progress + server validation |
| Live operations | Live-ops service | Versioned configuration |

## Regional model
Initial logical region IDs:
- `sa-east` — South America
- `na-east` — North America
- `eu-west` — Europe
- `ap-southeast` — Asia-Pacific

These are architecture labels, not deployed infrastructure. Select actual cloud regions only after latency, platform, legal, and cost testing.

## Evolution strategy
Start as a modular monolith with strict module boundaries. Split services only when scaling, reliability, or team ownership justifies the operational cost. Do not begin with dozens of independently deployed microservices.
