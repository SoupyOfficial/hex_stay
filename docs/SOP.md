# HexStay — AI Agent Build SOP

## 0) Mission

Production-ready hotel booking with conflict-free reservations, Stripe payments, and iCal sync. Stack: Java 21 + Spring Boot 3, Postgres 16 (+pg_partman), Redis, React + Tailwind, Docker Compose.

## 1) Repos and structure

`hexstay-api/`, `hexstay-web/`, `ops/`. Conventional Commits. PRs only.

## 2) Env + bootstrap

Compose services for API, Postgres, Redis, Stripe CLI, pgAdmin, Redis Commander. Spring profiles: `local`, `test`, `prod`. Liquibase for DDL.

## 3) Domain model

Entities: Hotel, RoomType, Room, RatePlan, InventoryBlock, Customer, User, Booking, BookingNight (partitioned), Payment, WaitlistEntry.

## 4) Consistency and locking

Optimistic lock on `Booking.version` plus Redis per-night mutex `lock:night:{roomId}:{date}`. Holds TTL 15m. Idempotency on POSTs.

## 5) API surface

Auth, calendar, bookings, payments intent, Stripe webhooks, iCal import/export, waitlist. OpenAPI and DTO validation. Problem+JSON errors.

## 6) Rate rules engine

Strategy pattern. Rules in `rate_plans.rules_json`.

## 7) iCal sync

ICS export with private token. Importer upserts by UID. Scheduled job with audit.

## 8) Payments

Server-side PaymentIntent. Webhook verified and idempotent.

## 9) Security baseline

OWASP ASVS L2. JWT with refresh rotation. RBAC. Rate limits. CORS allowlist. Audit trail. Backups.

## 10) Observability

Micrometer→Prometheus. Dashboards. Alerts on 5xx, PI failure, DB pressure, lock contention.

## 11) Performance targets

50 RPS mixed. p95 <250 ms reads, <500 ms booking POST. Lock contention <2%. k6 scripts.

## 12) Frontend scope

Public search, calendar, checkout, receipt. Owner dashboard with blocks, rates, iCal, metrics. React Query, Zod, Stripe Elements.

## 13) Testing

Unit, integration (Testcontainers), contract, E2E (Playwright), security, webhook order/idempotency, load.

## 14) CI/CD

GH Actions with build, tests, k6 smoke, SCA, image scan, staging deploy.

## 15) Coding standards

SOLID. Hexagonal. No entities in controllers. Problem+JSON handler. Spotless + Checkstyle.

## 16) Reservation pipeline

Quote → HOLD with per-night mutex and provisional `booking_nights` → PaymentIntent → webhook confirm → commit or rollback; cleanup on cancel/expire; waitlist auto-promote.

---

## 17) Development progress loop (agent)

Goal: continuous, prioritized delivery using logical steps.

### 17.1 Sources of truth

- `/docs/tasks.yaml` (backlog, features, bugs, chores).
- Git issues labeled `ready`, `blocked`, `security`, `perf`.
- Code TODO/FIXME markers.
- Test failures and coverage gaps.

### 17.2 Task model

```yaml
# /docs/tasks.yaml
- id: BK-0123
  title: Confirm booking revalidation
  type: feature|bug|chore|security|perf
  area: api.booking
  status: todo|in_progress|blocked|review|done
  impact: 1-5       # value
  urgency: 1-5      # deadlines or incidents
  effort: 1-5       # relative
  risk: 1-5         # prod risk
  deps: [BK-0101]   # task ids
  dod:              # definition of done checklist
    - unit tests added
    - integration tests pass
    - OpenAPI updated
    - metrics + logs added
    - docs updated
```

### 17.3 Selection algorithm

1. Sync `main`, run full test suite. Collect failing tests as high-priority bugs.
2. Build candidate list: `status in {todo,blocked(with deps done)}` plus open issues plus TODOs.
3. Score each item:

   ```
   score = 0.4*impact + 0.2*urgency - 0.2*risk - 0.1*effort + 0.1*security_or_perf_bonus
   ```
4. Filter by dependencies satisfied and area readiness in repo (matching modules exist).
5. Pick top score. If tie, choose smallest effort first.

### 17.4 Plan the chosen item

Create `/docs/plans/{id}.md` with:

- Context: current code paths, entities, endpoints touched.
- Contract deltas: OpenAPI changes, DB migrations, feature flags.
- Risks and rollback.
- Test plan: unit, integration, E2E.
- Observability: metrics, logs, alerts.

### 17.5 Execute

- Create branch `feat/{id}-{slug}`.
- If schema change: add Liquibase changeSet. Backfill or gated rollout.
- Implement smallest vertical slice first. Keep PR <400 LOC where possible.
- Update OpenAPI and client types. Add k6 if endpoint is hot path.
- Ensure idempotency and security checks.

### 17.6 Review and merge

- CI green. Reviewer checklist: SOLID, tests, metrics, docs, no secrets, Problem+JSON.
- Merge via squash. Tag release if user-visible.

### 17.7 Backlog hygiene

- After merge, scan for new TODOs. If empty or if an innovative **feasible** idea arises within constraints, append it to `/docs/tasks.yaml` with initial score and `status: todo`.
- Recompute scores. Start next iteration.

### 17.8 Pseudocode

```
candidates = gather(backlog, issues, TODOs, failing_tests)
for t in candidates:
  if deps_done(t) and area_exists_in_repo(t):
    t.score = 0.4*impact+0.2*urgency-0.2*risk-0.1*effort+bonus(t)
pick = argmax(t.score)
plan(pick); implement(pick); review(pick); merge(pick)
if backlog_empty() or feasible_innovation_found():
  add_to_backlog(new_item)
repeat
```

---

# Appendices

## A) Database schema (PostgreSQL 16 + pg_partman)

```sql
CREATE EXTENSION IF NOT EXISTS btree_gist;
CREATE SCHEMA IF NOT EXISTS partman;
CREATE EXTENSION IF NOT EXISTS pg_partman WITH SCHEMA partman;

CREATE TYPE booking_status AS ENUM ('HOLD','CONFIRMED','CANCELLED','EXPIRED','REFUNDED');
CREATE TYPE user_role AS ENUM ('OWNER','STAFF','ADMIN');

CREATE TABLE hotels (
  id UUID PRIMARY KEY,
  name TEXT NOT NULL,
  timezone TEXT NOT NULL,
  owner_id UUID NOT NULL,
  ical_private_token TEXT UNIQUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE room_types (
  id UUID PRIMARY KEY,
  hotel_id UUID NOT NULL REFERENCES hotels(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  capacity INT NOT NULL CHECK (capacity>0),
  UNIQUE(hotel_id,name)
);

CREATE TABLE rooms (
  id UUID PRIMARY KEY,
  hotel_id UUID NOT NULL REFERENCES hotels(id) ON DELETE CASCADE,
  room_type_id UUID NOT NULL REFERENCES room_types(id) ON DELETE RESTRICT,
  code TEXT NOT NULL,
  UNIQUE(hotel_id,code)
);

CREATE TABLE rate_plans (
  id UUID PRIMARY KEY,
  hotel_id UUID NOT NULL REFERENCES hotels(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  currency TEXT NOT NULL,
  base_price NUMERIC(12,2) NOT NULL CHECK (base_price>=0),
  rules_json JSONB NOT NULL DEFAULT '{}'::jsonb,
  UNIQUE(hotel_id,name)
);

CREATE TABLE inventory_blocks (
  id UUID PRIMARY KEY,
  hotel_id UUID NOT NULL REFERENCES hotels(id) ON DELETE CASCADE,
  room_id UUID NULL REFERENCES rooms(id) ON DELETE CASCADE,
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  reason TEXT NOT NULL,
  source TEXT NOT NULL DEFAULT 'manual',
  created_by UUID,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (end_date>start_date)
);
CREATE INDEX inv_blocks_range_idx
  ON inventory_blocks USING GIST (hotel_id, daterange(start_date,end_date,'[)'));

CREATE TABLE customers (
  id UUID PRIMARY KEY,
  email CITEXT NOT NULL UNIQUE,
  phone TEXT,
  name TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE users (
  id UUID PRIMARY KEY,
  email CITEXT NOT NULL UNIQUE,
  pw_hash TEXT NOT NULL,
  role user_role NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE bookings (
  id UUID PRIMARY KEY,
  hotel_id UUID NOT NULL REFERENCES hotels(id) ON DELETE CASCADE,
  customer_id UUID NOT NULL REFERENCES customers(id) ON DELETE RESTRICT,
  status booking_status NOT NULL,
  check_in DATE NOT NULL,
  check_out DATE NOT NULL,
  room_id UUID NOT NULL REFERENCES rooms(id) ON DELETE RESTRICT,
  rate_plan_id UUID NOT NULL REFERENCES rate_plans(id) ON DELETE RESTRICT,
  total_amount NUMERIC(12,2) NOT NULL CHECK (total_amount>=0),
  currency TEXT NOT NULL,
  idempotency_key TEXT UNIQUE,
  version BIGINT NOT NULL DEFAULT 0,
  created_by UUID,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (check_out>check_in)
);
CREATE INDEX bookings_hotel_range_idx ON bookings (hotel_id,check_in,check_out);

CREATE TABLE booking_nights (
  booking_id UUID NOT NULL REFERENCES bookings(id) ON DELETE CASCADE,
  room_id UUID NOT NULL REFERENCES rooms(id) ON DELETE CASCADE,
  stay_date DATE NOT NULL,
  PRIMARY KEY (room_id,stay_date)
);

SELECT partman.create_parent(
  p_parent_table    := 'public.booking_nights',
  p_control         := 'stay_date',
  p_type            := 'native',
  p_interval        := 'monthly',
  p_premake         := 6,
  p_start_partition := to_char((CURRENT_DATE - INTERVAL '1 month')::date,'YYYY-MM-01')
);

CREATE TABLE payments (
  id UUID PRIMARY KEY,
  booking_id UUID NOT NULL UNIQUE REFERENCES bookings(id) ON DELETE CASCADE,
  amount NUMERIC(12,2) NOT NULL,
  currency TEXT NOT NULL,
  stripe_pi TEXT NOT NULL UNIQUE,
  brand TEXT,
  last4 TEXT,
  status TEXT NOT NULL,
  idempotency_key TEXT UNIQUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE waitlist_entries (
  id UUID PRIMARY KEY,
  hotel_id UUID NOT NULL REFERENCES hotels(id) ON DELETE CASCADE,
  room_type_id UUID NOT NULL REFERENCES room_types(id) ON DELETE CASCADE,
  from_date DATE NOT NULL,
  to_date DATE NOT NULL,
  party_size INT NOT NULL CHECK (party_size>0),
  email CITEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'ACTIVE',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (to_date>from_date)
);
CREATE INDEX waitlist_range_idx ON waitlist_entries (hotel_id,room_type_id,from_date,to_date);
```

## B) OpenAPI 3.1 (subset)

```yaml
openapi: 3.1.0
info: { title: HexStay API, version: 0.1.0 }
servers: [ { url: https://api.hexstay.local } ]
security: [ { bearerAuth: [] } ]
paths:
  /auth/login:
    post:
      summary: Login
      requestBody:
        required: true
        content: { application/json: { schema: { $ref: '#/components/schemas/LoginRequest' } } }
      responses:
        '200': { description: Tokens, content: { application/json: { schema: { $ref: '#/components/schemas/AuthTokens' }}}}
        '401': { $ref: '#/components/responses/Unauthorized' }
  /hotels/{id}/calendar:
    get:
      summary: Availability
      parameters:
      - in: path; name: id; required: true; schema: { type: string, format: uuid }
      - in: query; name: from; required: true; schema: { type: string, format: date }
      - in: query; name: to; required: true; schema: { type: string, format: date }
      responses:
        '200':
          description: Calendar
          content: { application/json: { schema: { type: object, properties:
            { hotelId: { type: string, format: uuid }, days: { type: array, items: { $ref: '#/components/schemas/CalendarDay' } }}}}}
  /bookings:
    post:
      summary: Create HOLD
      parameters: [ { in: header, name: Idempotency-Key, required: true, schema: { type: string } } ]
      requestBody:
        required: true
        content: { application/json: { schema: { $ref: '#/components/schemas/BookingCreateRequest' } } }
      responses:
        '201': { description: Created, content: { application/json: { schema: { $ref: '#/components/schemas/BookingCreateResponse' }}}}
        '409': { description: Night conflict }
  /bookings/{id}/confirm:
    post:
      summary: Confirm after payment
      parameters: [ { in: path, name: id, required: true, schema: { type: string, format: uuid } } ]
      requestBody:
        required: true
        content: { application/json: { schema: { type: object, properties: { paymentIntentId: { type: string }}}}}
      responses:
        '200': { description: Confirmed, content: { application/json: { schema: { $ref: '#/components/schemas/Booking' }}}}
        '412': { description: Precondition failed }
  /payments/intent:
    post:
      summary: Create PaymentIntent
      parameters: [ { in: header, name: Idempotency-Key, required: true, schema: { type: string } } ]
      requestBody:
        required: true
        content: { application/json: { schema: { $ref: '#/components/schemas/PaymentIntentRequest' } } }
      responses:
        '200': { description: Client secret, content: { application/json: { schema: { $ref: '#/components/schemas/PaymentIntentResponse' }}}}
  /webhooks/stripe:
    post:
      summary: Stripe webhook
      requestBody: { required: true, content: { application/json: { schema: {} } } }
      responses: { '200': { description: OK } }
  /ical/{hotelId}/import:
    post:
      summary: Import ICS
      parameters: [ { in: path, name: hotelId, required: true, schema: { type: string, format: uuid } } ]
      requestBody: { required: true, content: { text/calendar: { schema: { type: string } } } }
      responses: { '202': { description: Scheduled } }
  /ical/{hotelId}/export:
    get:
      summary: Export ICS
      parameters:
      - { in: path, name: hotelId, required: true, schema: { type: string, format: uuid } }
      - { in: query, name: scope, schema: { type: string, enum: [bookings, blocks, all], default: all } }
      responses: { '200': { description: ICS, content: { text/calendar: { schema: { type: string } } } } }
  /waitlist:
    post:
      summary: Add to waitlist
      requestBody: { required: true, content: { application/json: { schema: { $ref: '#/components/schemas/WaitlistRequest' } } } }
      responses: { '202': { description: Accepted } }

components:
  securitySchemes: { bearerAuth: { type: http, scheme: bearer, bearerFormat: JWT } }
  responses:
    Unauthorized:
      description: Unauthorized
      content: { application/problem+json: { schema: { $ref: '#/components/schemas/Problem' } } }
  schemas:
    Problem: { type: object, properties: { type:{type:string}, title:{type:string}, status:{type:integer}, detail:{type:string}, instance:{type:string} } }
    LoginRequest: { type: object, required: [email,password], properties: { email:{type:string,format:email}, password:{type:string,minLength:8} } }
    AuthTokens: { type: object, properties: { accessToken:{type:string}, refreshToken:{type:string}, expiresIn:{type:integer} } }
    CalendarDay:
      type: object
      properties:
        date: { type: string, format: date }
        availabilityByRoomType:
          type: array
          items: { type: object, properties: { roomTypeId:{type:string,format:uuid}, available:{type:integer,minimum:0}, minPrice:{type:number} } }
    BookingStatus: { type: string, enum: [HOLD,CONFIRMED,CANCELLED,EXPIRED,REFUNDED] }
    BookingCreateRequest:
      type: object
      required: [hotelId,roomId,checkIn,checkOut,customer,ratePlanId,currency]
      properties:
        hotelId: { type: string, format: uuid }
        roomId: { type: string, format: uuid }
        ratePlanId: { type: string, format: uuid }
        checkIn: { type: string, format: date }
        checkOut: { type: string, format: date }
        currency: { type: string }
        customer: { type: object, required: [email,name], properties: { id:{type:string,format:uuid,nullable:true}, email:{type:string,format:email}, name:{type:string}, phone:{type:string} } }
    BookingCreateResponse:
      type: object
      properties: { bookingId:{type:string,format:uuid}, status:{$ref:'#/components/schemas/BookingStatus'}, amount:{type:number}, currency:{type:string}, clientSecret:{type:string} }
    Booking:
      type: object
      properties: { id:{type:string,format:uuid}, hotelId:{type:string,format:uuid}, roomId:{type:string,format:uuid}, ratePlanId:{type:string,format:uuid}, checkIn:{type:string,format:date}, checkOut:{type:string,format:date}, status:{$ref:'#/components/schemas/BookingStatus'}, totalAmount:{type:number}, currency:{type:string}, version:{type:integer} }
    PaymentIntentRequest: { type: object, required: [bookingId,amount,currency], properties: { bookingId:{type:string,format:uuid}, amount:{type:number}, currency:{type:string} } }
    PaymentIntentResponse: { type: object, properties: { paymentIntentId:{type:string}, clientSecret:{type:string} } }
    WaitlistRequest:
      type: object
      required: [hotelId,roomTypeId,fromDate,toDate,partySize,email]
      properties: { hotelId:{type:string,format:uuid}, roomTypeId:{type:string,format:uuid}, fromDate:{type:string,format:date}, toDate:{type:string,format:date}, partySize:{type:integer,minimum:1}, email:{type:string,format:email} }
```

## C) Docker Compose (local)

```yaml
version: "3.9"
name: hexstay
services:
  postgres:
    build: { context: ./postgres, dockerfile: Dockerfile }
    environment:
      POSTGRES_DB: hexstay
      POSTGRES_USER: hexstay
      POSTGRES_PASSWORD: hexstay
      TZ: UTC
    ports: [ "5432:5432" ]
    volumes:
      - pgdata:/var/lib/postgresql/data
      - ./postgres/init:/docker-entrypoint-initdb.d:ro
    healthcheck:
      test: ["CMD-SHELL","pg_isready -U hexstay -d hexstay"]
      interval: 10s
      timeout: 5s
      retries: 10

  redis:
    image: redis:7-alpine
    command: ["redis-server","--appendonly","yes"]
    ports: [ "6379:6379" ]
    volumes: [ "redisdata:/data" ]

  api:
    build: { context: ../hexstay-api, dockerfile: Dockerfile }
    env_file: ./.env.api
    ports: [ "8080:8080" ]
    depends_on:
      postgres: { condition: service_healthy }
      redis: { condition: service_started }
    healthcheck:
      test: ["CMD","curl","-f","http://localhost:8080/actuator/health"]
      interval: 15s
      timeout: 5s
      retries: 12

  stripe-cli:
    image: stripe/stripe-cli:latest
    environment: { STRIPE_API_KEY: ${STRIPE_API_KEY:-rk_test_xxx} }
    command: ["listen","--forward-to","api:8080/webhooks/stripe","--events","payment_intent.succeeded,payment_intent.payment_failed,payment_intent.canceled"]
    depends_on: [ api ]

  pgadmin:
    image: dpage/pgadmin4:8
    environment:
      PGADMIN_DEFAULT_EMAIL: admin@local
      PGADMIN_DEFAULT_PASSWORD: admin
    ports: [ "8081:80" ]
    depends_on: { postgres: { condition: service_healthy } }

  redis-commander:
    image: rediscommander/redis-commander:latest
    environment: { REDIS_HOSTS: local:redis:6379 }
    ports: [ "8082:8081" ]
    depends_on: [ redis ]

volumes:
  pgdata:
  redisdata:
```

### Postgres Dockerfile

```dockerfile
FROM postgres:16-bookworm
RUN apt-get update \
 && apt-get install -y postgresql-16-partman postgresql-16-btree-gist \
 && rm -rf /var/lib/apt/lists/*
```

### Init extensions

```sql
CREATE EXTENSION IF NOT EXISTS btree_gist;
CREATE SCHEMA IF NOT EXISTS partman;
CREATE EXTENSION IF NOT EXISTS pg_partman WITH SCHEMA partman;
ALTER SYSTEM SET shared_preload_libraries = 'pg_partman_bgw';
SELECT pg_reload_conf();
```
