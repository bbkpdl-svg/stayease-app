CREATE TABLE IF NOT EXISTS users (
  id            SERIAL PRIMARY KEY,
  name          TEXT NOT NULL,
  email         TEXT NOT NULL UNIQUE,
  phone         TEXT,
  password_hash TEXT NOT NULL,
  role          TEXT NOT NULL DEFAULT 'customer' CHECK (role IN ('customer', 'admin')),
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS hotels (
  id      TEXT PRIMARY KEY,
  name    TEXT NOT NULL,
  city    TEXT NOT NULL,
  rating  NUMERIC(2,1) NOT NULL DEFAULT 0,
  reviews INTEGER NOT NULL DEFAULT 0
);

-- A "room" is a room type; `units` is how many physical rooms of that type exist.
CREATE TABLE IF NOT EXISTS rooms (
  id          TEXT PRIMARY KEY,
  hotel_id    TEXT NOT NULL REFERENCES hotels(id),
  title       TEXT NOT NULL,
  type        TEXT NOT NULL CHECK (type IN ('Single Room','Double Room','Family Room','Suite')),
  price       NUMERIC(10,2) NOT NULL CHECK (price > 0),
  rating      NUMERIC(2,1) NOT NULL DEFAULT 0,
  reviews     INTEGER NOT NULL DEFAULT 0,
  max_guests  INTEGER NOT NULL CHECK (max_guests > 0),
  units       INTEGER NOT NULL DEFAULT 1 CHECK (units > 0),
  amenities   TEXT[] NOT NULL DEFAULT '{}',
  description TEXT NOT NULL DEFAULT '',
  images      TEXT[] NOT NULL DEFAULT '{}',
  active      BOOLEAN NOT NULL DEFAULT TRUE
);
CREATE INDEX IF NOT EXISTS rooms_hotel_idx ON rooms(hotel_id);

CREATE TABLE IF NOT EXISTS bookings (
  id             SERIAL PRIMARY KEY,
  ref            TEXT NOT NULL UNIQUE,
  user_id        INTEGER NOT NULL REFERENCES users(id),
  room_id        TEXT NOT NULL REFERENCES rooms(id),
  check_in       DATE NOT NULL,
  check_out      DATE NOT NULL,
  adults         INTEGER NOT NULL CHECK (adults >= 1),
  children       INTEGER NOT NULL DEFAULT 0 CHECK (children >= 0),
  rooms_count    INTEGER NOT NULL DEFAULT 1 CHECK (rooms_count BETWEEN 1 AND 4),
  subtotal       NUMERIC(10,2) NOT NULL,
  taxes          NUMERIC(10,2) NOT NULL,
  service_fee    NUMERIC(10,2) NOT NULL,
  total          NUMERIC(10,2) NOT NULL,
  guest_name     TEXT NOT NULL,
  guest_email    TEXT NOT NULL,
  guest_phone    TEXT NOT NULL,
  notes          TEXT,
  payment_method TEXT NOT NULL CHECK (payment_method IN ('card','hotel')),
  status         TEXT NOT NULL DEFAULT 'confirmed' CHECK (status IN ('confirmed','cancelled')),
  created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
  cancelled_at   TIMESTAMPTZ,
  CHECK (check_out > check_in)
);
CREATE INDEX IF NOT EXISTS bookings_room_dates_idx ON bookings(room_id, check_in, check_out) WHERE status = 'confirmed';
CREATE INDEX IF NOT EXISTS bookings_user_idx ON bookings(user_id);

CREATE TABLE IF NOT EXISTS favorites (
  user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  room_id TEXT    NOT NULL REFERENCES rooms(id) ON DELETE CASCADE,
  PRIMARY KEY (user_id, room_id)
);
