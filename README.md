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

The API will start on http://localhost:8080 and expose health at `/actuator/health`.

Services:
- Postgres: localhost:5432 (hexstay/hexstay)
- Redis: localhost:6379
- pgAdmin: http://localhost:8081 (admin@local / admin)
- Redis Commander: http://localhost:8082

To stop:
```powershell
cd ops; docker compose down -v
```

Option B: Run the API from your IDE with a local DB

1) Start the DB/Redis only:
```powershell
cd ops
docker compose up -d postgres redis
```

2) In your IDE, run the Spring Boot app with these environment variables (or copy from `ops/.env.api`):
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
