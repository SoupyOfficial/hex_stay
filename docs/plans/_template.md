# Plan: {{id}} — {{title}}

- Area: {{area}}
- Date: {{date}}
- Status: planned
- Owner: <owner>

## Context

Describe current code paths, entities, and endpoints touched. Link to classes like `BookingsController`, services, repositories, and Liquibase changeSets.

## Contract deltas

- OpenAPI: list schema/endpoint changes and examples
- Database: new tables/columns/indexes; Liquibase changeSets; backfills
- Feature flags / config toggles

## Risks and rollback

- Risks: what can go wrong and expected blast radius
- Rollback: how to safely revert or disable

## Test plan

- Unit: list specific functions and edge cases
- Integration (Testcontainers): DB state setup, API calls, idempotency/replay
- Contract: OpenAPI request/response validation
- E2E (optional): flows across API + webhook
- Security: authN/Z, input validation, Problem+JSON
- Load: k6 smoke for hot paths

## Observability

- Metrics: counters/timers (Micrometer)
- Logs: structured logs for critical steps
- Alerts: thresholds (5xx, payment failure, DB pressure, lock contention)

## Definition of Done

- [ ] Unit tests added
- [ ] Integration tests pass
- [ ] OpenAPI updated
- [ ] Metrics + logs added
- [ ] Docs updated

## Implementation notes

Sketch sequencing, data structures, and non-obvious decisions here.
