-- =====================================================================
-- LuxDar — Complément réservation Phase 2
-- Ne recrée pas la base : ajoute uniquement contraintes, index et champs
-- nécessaires au calendrier, disponibilité, prix dynamique, demandes et
-- rendez-vous agent.
-- =====================================================================

ALTER TABLE bookings
  ADD COLUMN IF NOT EXISTS booking_type VARCHAR(20) NOT NULL DEFAULT 'instant',
  ADD COLUMN IF NOT EXISTS price_breakdown JSONB,
  ADD COLUMN IF NOT EXISTS requested_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  ADD COLUMN IF NOT EXISTS confirmed_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS cancelled_at TIMESTAMPTZ;

DO $$ BEGIN
  ALTER TABLE bookings
    ADD CONSTRAINT chk_bookings_dates CHECK (check_out > check_in);
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  ALTER TABLE bookings
    ADD CONSTRAINT chk_bookings_guests CHECK (guests > 0);
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  ALTER TABLE bookings
    ADD CONSTRAINT chk_bookings_type CHECK (booking_type IN ('instant','request'));
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

CREATE INDEX IF NOT EXISTS idx_bookings_property_dates
  ON bookings(property_id, check_in, check_out);

CREATE INDEX IF NOT EXISTS idx_bookings_client_created
  ON bookings(client_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_bookings_active_status
  ON bookings(property_id, status)
  WHERE status IN ('pending','confirmed');

ALTER TABLE availability
  ALTER COLUMN nightly_price SET DEFAULT 0;

CREATE INDEX IF NOT EXISTS idx_availability_property_date_available
  ON availability(property_id, date, is_available);

ALTER TABLE short_rental_config
  ADD COLUMN IF NOT EXISTS weekend_multiplier NUMERIC(5,2) NOT NULL DEFAULT 1.10,
  ADD COLUMN IF NOT EXISTS demand_book BOOLEAN NOT NULL DEFAULT TRUE;

DO $$ BEGIN
  ALTER TABLE short_rental_config
    ADD CONSTRAINT chk_short_rental_min_max CHECK (min_nights > 0 AND max_nights >= min_nights);
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  ALTER TABLE short_rental_config
    ADD CONSTRAINT chk_short_rental_guests CHECK (max_guests IS NULL OR max_guests > 0);
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

CREATE TABLE IF NOT EXISTS agent_appointments (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  property_id   UUID NOT NULL REFERENCES properties(id) ON DELETE CASCADE,
  client_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  agent_user_id UUID REFERENCES users(id) ON DELETE SET NULL,
  visit_id      UUID REFERENCES visit_requests(id) ON DELETE CASCADE,
  starts_at     TIMESTAMPTZ NOT NULL,
  ends_at       TIMESTAMPTZ NOT NULL,
  status        visit_status NOT NULL DEFAULT 'requested',
  message       TEXT,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

DO $$ BEGIN
  CREATE TRIGGER trg_agent_appointments_updated BEFORE UPDATE ON agent_appointments
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  ALTER TABLE agent_appointments
    ADD CONSTRAINT chk_agent_appointments_time CHECK (ends_at > starts_at);
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

CREATE INDEX IF NOT EXISTS idx_agent_appointments_agent_time
  ON agent_appointments(agent_user_id, starts_at DESC);

CREATE INDEX IF NOT EXISTS idx_agent_appointments_client_time
  ON agent_appointments(client_id, starts_at DESC);

CREATE INDEX IF NOT EXISTS idx_agent_appointments_property_time
  ON agent_appointments(property_id, starts_at DESC);

-- Empêche deux rendez-vous actifs exactement au même horaire pour le même agent.
CREATE UNIQUE INDEX IF NOT EXISTS uq_agent_appointments_active_slot
  ON agent_appointments(agent_user_id, starts_at)
  WHERE status IN ('requested','accepted','rescheduled');
