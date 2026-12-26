# Security Baseline

## Required controls
- Never embed database credentials or service secrets in the game client.
- Validate all API input with schemas and enforce request size limits.
- Apply authentication, authorization, rate limiting, and abuse monitoring before public exposure.
- Enforce server-side ownership checks for every player resource.
- Use idempotency keys for economy and inventory mutations.
- Record privileged and economy-affecting actions in append-only audit events.
- Encrypt traffic in transit and use managed secret storage in hosted environments.
- Back up durable data and regularly test restoration.

## Before production
Threat model account takeover, cheating, duplication, replay, service abuse, denial of service, insider misuse, and data loss. Obtain platform-specific security and privacy review.
