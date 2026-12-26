# Security Baseline

## Implemented controls

- Validate registration-intent input with a shared Zod contract.
- Enforce a 256 KiB JSON body limit.
- Apply a Redis-backed atomic fixed-window limit of 8 requests per client IP per 60 seconds to registration-intent validation.
- Fail closed with HTTP 503 if rate-limit storage is unavailable.
- Hash client IP values before using them in Redis keys.
- Generate request IDs and redact authorization and cookie headers from structured logs.
- Validate runtime configuration at startup; local .env values do not override environment variables injected by the host.
- Keep database credentials and service secrets out of the game client and source control.
- Use database foreign keys and unique constraints for account and platform-identity ownership.

## Required before public exposure

- Integrate a verified identity provider and validate its tokens.
- Add authentication and authorization before player-specific reads or writes.
- Configure trusted proxy addresses explicitly before using client IPs behind a load balancer.
- Extend rate limits to every public endpoint and add abuse monitoring.
- Add server-side ownership checks for every player resource.
- Use idempotency keys for economy and inventory mutations.
- Record privileged and economy-affecting actions in append-only audit events.
- Encrypt traffic in transit and use managed secret storage in hosted environments.
- Back up durable data and regularly test restoration.

## Before production

Threat model account takeover, cheating, duplication, replay, service abuse, denial of service, insider misuse, and data loss. Obtain platform-specific security and privacy review.
