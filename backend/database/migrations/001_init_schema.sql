-- =====================================================================
-- LuxDar — Schéma initial (PostgreSQL 15+)
-- Phase 1 : authentification, biens, géolocalisation, réservations,
-- visites, favoris, avis, messages, paiements, notifications.
-- =====================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";          -- gen_random_uuid()
-- CREATE EXTENSION IF NOT EXISTS "postgis";        -- Phase 2 (cartes avancées)

-- ===== ENUMS =========================================================
DO $$ BEGIN
  CREATE TYPE user_role         AS ENUM ('client','agent','owner','admin');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE transaction_type  AS ENUM ('short_rental','long_rental','sale');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE property_type     AS ENUM ('apartment','villa','house','riad','studio','land','commercial','office');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE property_status   AS ENUM ('draft','pending','available','reserved','sold','rented','archived');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE booking_status    AS ENUM ('pending','confirmed','cancelled','completed','rejected');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE visit_status      AS ENUM ('requested','accepted','rescheduled','completed','cancelled');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE payment_status    AS ENUM ('pending','succeeded','failed','refunded');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE notification_type AS ENUM ('booking','message','price_drop','new_match','visit','review','system');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

-- ===== UTIL : trigger updated_at =====================================
CREATE OR REPLACE FUNCTION set_updated_at() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN NEW.updated_at = now(); RETURN NEW; END $$;

-- ===== USERS =========================================================
CREATE TABLE IF NOT EXISTS users (
  id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email            VARCHAR(190) UNIQUE NOT NULL,
  phone            VARCHAR(32) UNIQUE,
  password_hash    VARCHAR(255),
  first_name       VARCHAR(80),
  last_name        VARCHAR(80),
  avatar_url       TEXT,
  role             user_role NOT NULL DEFAULT 'client',
  language         VARCHAR(5) DEFAULT 'fr',
  email_verified   BOOLEAN NOT NULL DEFAULT FALSE,
  phone_verified   BOOLEAN NOT NULL DEFAULT FALSE,
  kyc_verified     BOOLEAN NOT NULL DEFAULT FALSE,
  is_active        BOOLEAN NOT NULL DEFAULT TRUE,
  google_id        VARCHAR(190) UNIQUE,
  apple_id         VARCHAR(190) UNIQUE,
  last_login_at    TIMESTAMPTZ,
  created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at       TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TRIGGER trg_users_updated BEFORE UPDATE ON users
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- Codes OTP (email + sms)
CREATE TABLE IF NOT EXISTS otp_codes (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id      UUID REFERENCES users(id) ON DELETE CASCADE,
  channel      VARCHAR(10) NOT NULL,     -- 'email' | 'sms'
  code_hash    VARCHAR(255) NOT NULL,
  purpose      VARCHAR(30) NOT NULL,     -- 'verify_email','verify_phone','reset_password','2fa'
  expires_at   TIMESTAMPTZ NOT NULL,
  consumed_at  TIMESTAMPTZ,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_otp_user_purpose ON otp_codes(user_id, purpose);

-- Refresh tokens
CREATE TABLE IF NOT EXISTS refresh_tokens (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token_hash  VARCHAR(255) NOT NULL UNIQUE,
  user_agent  TEXT,
  ip          VARCHAR(64),
  expires_at  TIMESTAMPTZ NOT NULL,
  revoked_at  TIMESTAMPTZ,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ===== GEO : cities + neighborhoods ==================================
CREATE TABLE IF NOT EXISTS cities (
  id          SERIAL PRIMARY KEY,
  name        VARCHAR(120) NOT NULL UNIQUE,
  region      VARCHAR(120),
  latitude    DOUBLE PRECISION,
  longitude   DOUBLE PRECISION,
  is_popular  BOOLEAN NOT NULL DEFAULT FALSE,
  cover_url   TEXT
);

CREATE TABLE IF NOT EXISTS neighborhoods (
  id         SERIAL PRIMARY KEY,
  city_id    INT NOT NULL REFERENCES cities(id) ON DELETE CASCADE,
  name       VARCHAR(160) NOT NULL,
  latitude   DOUBLE PRECISION,
  longitude  DOUBLE PRECISION,
  UNIQUE(city_id, name)
);

-- ===== AGENTS / OWNERS ==============================================
CREATE TABLE IF NOT EXISTS agents (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id         UUID NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
  agency_name     VARCHAR(180),
  bio             TEXT,
  rating          NUMERIC(3,2) DEFAULT 0,
  total_reviews   INT DEFAULT 0,
  is_verified     BOOLEAN NOT NULL DEFAULT FALSE,
  license_number  VARCHAR(80),
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ===== PROPERTIES ====================================================
CREATE TABLE IF NOT EXISTS properties (
  id                 UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  agent_id           UUID REFERENCES agents(id) ON DELETE SET NULL,
  owner_id           UUID REFERENCES users(id) ON DELETE SET NULL,
  title              VARCHAR(220) NOT NULL,
  slug               VARCHAR(240) UNIQUE,
  description        TEXT,
  transaction_type   transaction_type NOT NULL,
  property_type      property_type    NOT NULL,
  status             property_status  NOT NULL DEFAULT 'available',
  price              NUMERIC(14,2) NOT NULL,     -- DH, sens varie par transaction_type
  currency           VARCHAR(3) NOT NULL DEFAULT 'MAD',
  surface_m2         INT,
  rooms              INT DEFAULT 0,
  bedrooms           INT DEFAULT 0,
  bathrooms          INT DEFAULT 0,
  floor              INT,
  is_furnished       BOOLEAN DEFAULT FALSE,
  is_luxury          BOOLEAN DEFAULT FALSE,
  city_id            INT REFERENCES cities(id) ON DELETE SET NULL,
  neighborhood_id    INT REFERENCES neighborhoods(id) ON DELETE SET NULL,
  address            VARCHAR(255),
  latitude           DOUBLE PRECISION,
  longitude          DOUBLE PRECISION,
  views_count        INT DEFAULT 0,
  favorites_count    INT DEFAULT 0,
  rating             NUMERIC(3,2) DEFAULT 0,
  reviews_count      INT DEFAULT 0,
  published_at       TIMESTAMPTZ,
  created_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at         TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TRIGGER trg_properties_updated BEFORE UPDATE ON properties
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE INDEX IF NOT EXISTS idx_properties_city        ON properties(city_id);
CREATE INDEX IF NOT EXISTS idx_properties_type        ON properties(property_type);
CREATE INDEX IF NOT EXISTS idx_properties_transaction ON properties(transaction_type);
CREATE INDEX IF NOT EXISTS idx_properties_status      ON properties(status);
CREATE INDEX IF NOT EXISTS idx_properties_price       ON properties(price);
CREATE INDEX IF NOT EXISTS idx_properties_lat_lng     ON properties(latitude, longitude);

-- Images
CREATE TABLE IF NOT EXISTS property_images (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  property_id UUID NOT NULL REFERENCES properties(id) ON DELETE CASCADE,
  url         TEXT NOT NULL,
  is_cover    BOOLEAN NOT NULL DEFAULT FALSE,
  position    INT NOT NULL DEFAULT 0,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_property_images_prop ON property_images(property_id);

-- Equipements / features (Wi-Fi, piscine, parking, etc.)
CREATE TABLE IF NOT EXISTS features (
  id     SERIAL PRIMARY KEY,
  code   VARCHAR(40) NOT NULL UNIQUE,
  label  VARCHAR(120) NOT NULL,
  icon   VARCHAR(60)
);

CREATE TABLE IF NOT EXISTS property_features (
  property_id UUID NOT NULL REFERENCES properties(id) ON DELETE CASCADE,
  feature_id  INT  NOT NULL REFERENCES features(id) ON DELETE CASCADE,
  PRIMARY KEY (property_id, feature_id)
);

-- ===== BOOKINGS (location courte/longue) =============================
CREATE TABLE IF NOT EXISTS bookings (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  property_id  UUID NOT NULL REFERENCES properties(id) ON DELETE CASCADE,
  client_id    UUID NOT NULL REFERENCES users(id)      ON DELETE CASCADE,
  check_in     DATE NOT NULL,
  check_out    DATE NOT NULL,
  guests       INT  NOT NULL DEFAULT 1,
  nights       INT  GENERATED ALWAYS AS (GREATEST((check_out - check_in)::int, 0)) STORED,
  total_amount NUMERIC(14,2) NOT NULL,
  status       booking_status NOT NULL DEFAULT 'pending',
  notes        TEXT,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TRIGGER trg_bookings_updated BEFORE UPDATE ON bookings
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ===== VISIT REQUESTS (vente / location longue) ======================
CREATE TABLE IF NOT EXISTS visit_requests (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  property_id   UUID NOT NULL REFERENCES properties(id) ON DELETE CASCADE,
  client_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  requested_at  TIMESTAMPTZ NOT NULL,
  status        visit_status NOT NULL DEFAULT 'requested',
  message       TEXT,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ===== FAVORITES + LISTES ============================================
CREATE TABLE IF NOT EXISTS favorite_lists (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  name        VARCHAR(120) NOT NULL,
  is_default  BOOLEAN NOT NULL DEFAULT FALSE,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS favorites (
  user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  property_id UUID NOT NULL REFERENCES properties(id) ON DELETE CASCADE,
  list_id     UUID REFERENCES favorite_lists(id) ON DELETE SET NULL,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, property_id)
);

-- ===== REVIEWS =======================================================
CREATE TABLE IF NOT EXISTS reviews (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  property_id   UUID NOT NULL REFERENCES properties(id) ON DELETE CASCADE,
  author_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  rating        NUMERIC(2,1) NOT NULL CHECK (rating BETWEEN 0 AND 5),
  cleanliness   NUMERIC(2,1),
  location      NUMERIC(2,1),
  communication NUMERIC(2,1),
  value         NUMERIC(2,1),
  comment       TEXT,
  reply         TEXT,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ===== MESSAGES (chat) ===============================================
CREATE TABLE IF NOT EXISTS conversations (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  property_id UUID REFERENCES properties(id) ON DELETE SET NULL,
  client_id   UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  agent_id    UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (property_id, client_id, agent_id)
);

CREATE TABLE IF NOT EXISTS messages (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  conversation_id UUID NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
  sender_id       UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  body            TEXT,
  attachment_url  TEXT,
  read_at         TIMESTAMPTZ,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_messages_conv ON messages(conversation_id, created_at);

-- ===== PAYMENTS / INVOICES ===========================================
CREATE TABLE IF NOT EXISTS payments (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_id    UUID REFERENCES bookings(id) ON DELETE SET NULL,
  user_id       UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  amount        NUMERIC(14,2) NOT NULL,
  currency      VARCHAR(3) NOT NULL DEFAULT 'MAD',
  provider      VARCHAR(40),                    -- stripe, applepay, googlepay
  provider_ref  VARCHAR(190),
  status        payment_status NOT NULL DEFAULT 'pending',
  invoice_url   TEXT,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ===== NOTIFICATIONS =================================================
CREATE TABLE IF NOT EXISTS notifications (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  type       notification_type NOT NULL,
  title      VARCHAR(180) NOT NULL,
  body       TEXT,
  data       JSONB,
  read_at    TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_notifications_user_unread ON notifications(user_id, read_at);

-- ===== REPORTS (modération) ==========================================
CREATE TABLE IF NOT EXISTS reports (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reporter_id  UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  property_id  UUID REFERENCES properties(id) ON DELETE CASCADE,
  user_id      UUID REFERENCES users(id) ON DELETE CASCADE,
  reason       VARCHAR(120) NOT NULL,
  details      TEXT,
  resolved     BOOLEAN NOT NULL DEFAULT FALSE,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ===== ALERTS (Phase 3 — recherches sauvegardées) ====================
CREATE TABLE IF NOT EXISTS search_alerts (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  name       VARCHAR(160),
  criteria   JSONB NOT NULL,
  is_active  BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ===== DOCUMENTS (Phase 4 — KYC + contrats) ==========================
CREATE TABLE IF NOT EXISTS documents (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  related_type VARCHAR(40),       -- 'user', 'property', 'booking'
  related_id   UUID,
  kind         VARCHAR(40),       -- 'cin','passport','contract','title','income'
  url          TEXT NOT NULL,
  signed       BOOLEAN NOT NULL DEFAULT FALSE,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);
