-- 0001-core.sql
-- Extensions and schemas
CREATE EXTENSION IF NOT EXISTS btree_gist;
CREATE EXTENSION IF NOT EXISTS citext;
CREATE SCHEMA IF NOT EXISTS partman;
CREATE EXTENSION IF NOT EXISTS pg_partman WITH SCHEMA partman;

-- Enums
CREATE TYPE booking_status AS ENUM ('HOLD','CONFIRMED','CANCELLED','EXPIRED','REFUNDED');
CREATE TYPE user_role AS ENUM ('OWNER','STAFF','ADMIN');

-- Core tables
CREATE TABLE hotels (
  id            UUID PRIMARY KEY,
  name          TEXT NOT NULL,
  timezone      TEXT NOT NULL,
  owner_id      UUID NOT NULL,
  ical_private_token TEXT UNIQUE,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE room_types (
  id         UUID PRIMARY KEY,
  hotel_id   UUID NOT NULL REFERENCES hotels(id) ON DELETE CASCADE,
  name       TEXT NOT NULL,
  capacity   INT  NOT NULL CHECK (capacity > 0),
  UNIQUE (hotel_id, name)
);

CREATE TABLE rooms (
  id            UUID PRIMARY KEY,
  hotel_id      UUID NOT NULL REFERENCES hotels(id) ON DELETE CASCADE,
  room_type_id  UUID NOT NULL REFERENCES room_types(id) ON DELETE RESTRICT,
  code          TEXT NOT NULL,
  UNIQUE (hotel_id, code)
);

CREATE TABLE rate_plans (
  id         UUID PRIMARY KEY,
  hotel_id   UUID NOT NULL REFERENCES hotels(id) ON DELETE CASCADE,
  name       TEXT NOT NULL,
  currency   TEXT NOT NULL,
  base_price NUMERIC(12,2) NOT NULL CHECK (base_price >= 0),
  rules_json JSONB NOT NULL DEFAULT '{}'::jsonb,
  UNIQUE (hotel_id, name)
);

CREATE TABLE inventory_blocks (
  id         UUID PRIMARY KEY,
  hotel_id   UUID NOT NULL REFERENCES hotels(id) ON DELETE CASCADE,
  room_id    UUID NULL REFERENCES rooms(id) ON DELETE CASCADE,
  start_date DATE NOT NULL,
  end_date   DATE NOT NULL,
  reason     TEXT NOT NULL,
  source     TEXT NOT NULL DEFAULT 'manual',
  created_by UUID,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (end_date > start_date)
);

CREATE INDEX inv_blocks_range_idx ON inventory_blocks
  USING GIST (hotel_id, daterange(start_date, end_date, '[)'));

CREATE TABLE customers (
  id       UUID PRIMARY KEY,
  email    CITEXT NOT NULL UNIQUE,
  phone    TEXT,
  name     TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE users (
  id        UUID PRIMARY KEY,
  email     CITEXT NOT NULL UNIQUE,
  pw_hash   TEXT NOT NULL,
  role      user_role NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE bookings (
  id           UUID PRIMARY KEY,
  hotel_id     UUID NOT NULL REFERENCES hotels(id) ON DELETE CASCADE,
  customer_id  UUID NOT NULL REFERENCES customers(id) ON DELETE RESTRICT,
  status       booking_status NOT NULL,
  check_in     DATE NOT NULL,
  check_out    DATE NOT NULL,
  room_id      UUID NOT NULL REFERENCES rooms(id) ON DELETE RESTRICT,
  rate_plan_id UUID NOT NULL REFERENCES rate_plans(id) ON DELETE RESTRICT,
  total_amount NUMERIC(12,2) NOT NULL CHECK (total_amount >= 0),
  currency     TEXT NOT NULL,
  idempotency_key TEXT UNIQUE,
  version      BIGINT NOT NULL DEFAULT 0,
  created_by   UUID,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (check_out > check_in)
);

CREATE INDEX bookings_hotel_range_idx ON bookings (hotel_id, check_in, check_out);

CREATE TABLE booking_nights (
  booking_id UUID NOT NULL REFERENCES bookings(id) ON DELETE CASCADE,
  room_id    UUID NOT NULL REFERENCES rooms(id) ON DELETE CASCADE,
  stay_date  DATE NOT NULL,
  PRIMARY KEY (room_id, stay_date)
);

-- Guarded pg_partman parent creation; safe if extension not present
DO $$
BEGIN
  IF to_regproc('partman.create_parent') IS NOT NULL THEN
    PERFORM partman.create_parent(
      p_parent_table := 'public.booking_nights',
      p_control := 'stay_date',
      p_type := 'native',
      p_interval := 'monthly',
      p_premake := 6,
      p_start_partition := to_char((CURRENT_DATE - INTERVAL '1 month')::date, 'YYYY-MM-01')
    );
  ELSE
    RAISE NOTICE 'pg_partman not available; skipping partition parent creation';
  END IF;
END
$$;

CREATE TABLE payments (
  id              UUID PRIMARY KEY,
  booking_id      UUID NOT NULL UNIQUE REFERENCES bookings(id) ON DELETE CASCADE,
  amount          NUMERIC(12,2) NOT NULL,
  currency        TEXT NOT NULL,
  stripe_pi       TEXT NOT NULL UNIQUE,
  brand           TEXT,
  last4           TEXT,
  status          TEXT NOT NULL,
  idempotency_key TEXT UNIQUE,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE waitlist_entries (
  id         UUID PRIMARY KEY,
  hotel_id   UUID NOT NULL REFERENCES hotels(id) ON DELETE CASCADE,
  room_type_id UUID NOT NULL REFERENCES room_types(id) ON DELETE CASCADE,
  from_date  DATE NOT NULL,
  to_date    DATE NOT NULL,
  party_size INT NOT NULL CHECK (party_size > 0),
  email      CITEXT NOT NULL,
  status     TEXT NOT NULL DEFAULT 'ACTIVE',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (to_date > from_date)
);

CREATE INDEX waitlist_range_idx ON waitlist_entries (hotel_id, room_type_id, from_date, to_date);
