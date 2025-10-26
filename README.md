# HexStay API (monorepo slice)

This repo contains the Spring Boot 3 (Java 21) API for HexStay plus ops scaffolding and database migrations.

## What’s included

- Liquibase migrations with PostgreSQL 16 + pg_partman partitioning
- OpenAPI 3.1 spec at `openapi/hexstay.yaml`
- Docker Compose for local dev: Postgres (with pg_partman), Redis, API, Stripe CLI, pgAdmin, Redis Commander

## Local development

Option A: Run everything with Docker Compose (recommended)

```powershell
# from repo root
cd ops
# build and start the stack (first time will build DB image with pg_partman and API)
docker compose up -d --build
# view logs for API
docker compose logs -f api
```

The API will start on <http://localhost:8080> and expose health at `/actuator/health`.

Services:

- Postgres: localhost:5432 (hexstay/hexstay)
- Redis: localhost:6379
- pgAdmin: <http://localhost:8081> (admin@local / admin)
- Redis Commander: <http://localhost:8082>

To stop:

```powershell
cd ops; docker compose down -v
```

### Verify Postgres extensions and partitions

Once the stack is up, you can verify that required extensions are installed and that `booking_nights` is registered with pg_partman:

Option A: Run the helper script

```powershell
# from repo root
./scripts/check-db.ps1
```

Tip: If you're currently in the `ops` folder, run it as:

```powershell
../scripts/check-db.ps1
```

It prints:

- Installed extensions among: btree_gist, citext, pg_partman
- Partman parent configuration row for `public.booking_nights`
- Existence of the current month partition (e.g., `booking_nights_p20251001`)

Option B: Run SQL manually

```powershell
cd ops
docker compose exec -T postgres psql -U hexstay -d hexstay -c "SELECT extname FROM pg_extension WHERE extname IN ('btree_gist','citext','pg_partman') ORDER BY 1;"
docker compose exec -T postgres psql -U hexstay -d hexstay -c "SELECT parent_table, control, partition_type, premake FROM partman.part_config WHERE parent_table = 'public.booking_nights';"
docker compose exec -T postgres psql -U hexstay -d hexstay -c "SELECT to_regclass('public.booking_nights_p' || to_char(date_trunc(''month'', current_date), 'YYYYMMDD')) AS current_partition;"
```

Option B: Run the API from your IDE with a local DB

1. Start the DB/Redis only:

```powershell
cd ops
docker compose up -d postgres redis
```

1. In your IDE, run the Spring Boot app with these environment variables (or copy from `ops/.env.api`):

- SPRING_DATASOURCE_URL=jdbc:postgresql://localhost:5432/hexstay
- SPRING_DATASOURCE_USERNAME=hexstay
- SPRING_DATASOURCE_PASSWORD=hexstay
- SPRING_JPA_HIBERNATE_DDL_AUTO=validate
- SPRING_REDIS_HOST=localhost

Liquibase will run automatically and apply `db/changelog/0001-core.sql`.

## Tests

Unit test does a lightweight context load without a database. Testcontainers-based bootstrap is available via `TestHexStayApplication` if you want to run with containers from your IDE.

Run tests:

```powershell
# from repo root
./mvnw.cmd -q test
```

## OpenAPI

The spec lives at `openapi/hexstay.yaml`. In a follow-up we can wire springdoc-openapi for live docs and enforce request/response validation.

## Notes

- The pg_partman parent creation is guarded in SQL (no-op if extension is unavailable) so Liquibase can run against non-partman DBs.
- For Compose, Postgres image is built with `postgresql-16-partman` and `btree_gist` packages installed and extensions created at init.
- For security and payments, placeholders are present in `ops/.env.api` (JWT, Stripe). Replace with your own for local testing.

### Auth error responses (Problem+JSON)

In development (without a valid `JWT_PUBLIC_KEY`), endpoints are open except webhooks and ical. When a JWT key is provided, the app acts as an OAuth2 resource server. We can extend the security config with a custom `AuthenticationEntryPoint` and `AccessDeniedHandler` to always emit `application/problem+json` for `401`/`403`—open a ticket if you want this in the next pass.

## Development progress loop

Backlog lives at `docs/tasks.yaml` (JSON-compatible YAML). Each item tracks impact, urgency, effort, risk, deps, and a DoD checklist. Use the helper script to pick the next task and optionally generate a plan stub:

```powershell
# from repo root
pwsh ./scripts/select-next-task.ps1 -Top 5 -CreatePlan
```

Scoring formula:

```text
score = 0.4*impact + 0.2*urgency - 0.2*risk - 0.1*effort + 0.1*security_or_perf_bonus
```

Plans are created under `docs/plans/{id}.md` using `docs/plans/_template.md`. Keep them short and actionable: context, contract deltas (OpenAPI/DB), risks/rollback, test plan, and observability. Merge updates alongside the code.
