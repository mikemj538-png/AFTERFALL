# Regional topology

The proposed first deployment regions are logical targets, not deployed infrastructure:

| Region key | Intended coverage |
|---|---|
| sa-east | South America |
| na-east | North America |
| eu-west | Europe |
| ap-southeast | Asia-Pacific |

## Design
- Global control plane owns accounts, cross-platform identity links, character profile metadata, organization membership, and region discovery.
- Regional data planes own dedicated game-server processes, active world instances, match/session runtime, and region-local transient state.
- A player's preferred home region is a matchmaking preference, not a guarantee of lowest latency.
- Region transfer must be an explicit, validated operation; never duplicate ownership of a live character session.
- Cross-region operations should use versioned contracts and durable messages rather than direct writes into another region's runtime database.

## Not deployed
No cloud regions, Kubernetes clusters, dedicated game servers, global load balancer, or cross-region replication are provisioned by this repository yet.
