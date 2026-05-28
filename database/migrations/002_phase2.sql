-- =====================================================================
-- LuxDar — Migration Phase 2
-- Historique recherches, points d'intérêt, disponibilités calendrier.
-- =====================================================================

-- Historique de recherches utilisateur
CREATE TABLE IF NOT EXISTS search_history (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  query       VARCHAR(255),
  filters     JSONB,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_search_history_user ON search_history(user_id, created_at DESC);

-- Points d'intérêt (POI) : écoles, hôpitaux, mosquées, cafés, plages…
DO $$ BEGIN
  CREATE TYPE poi_type AS ENUM ('school','hospital','mosque','cafe','restaurant','mall','beach','airport','park','pharmacy','gas_station');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

CREATE TABLE IF NOT EXISTS points_of_interest (
  id          SERIAL PRIMARY KEY,
  city_id     INT REFERENCES cities(id) ON DELETE SET NULL,
  type        poi_type NOT NULL,
  name        VARCHAR(180) NOT NULL,
  latitude    DOUBLE PRECISION NOT NULL,
  longitude   DOUBLE PRECISION NOT NULL,
  address     VARCHAR(255),
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_poi_city_type ON points_of_interest(city_id, type);
CREATE INDEX IF NOT EXISTS idx_poi_lat_lng   ON points_of_interest(latitude, longitude);

-- Disponibilités (calendrier courte durée)
CREATE TABLE IF NOT EXISTS availability (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  property_id  UUID NOT NULL REFERENCES properties(id) ON DELETE CASCADE,
  date         DATE NOT NULL,
  is_available BOOLEAN NOT NULL DEFAULT TRUE,
  nightly_price NUMERIC(14,2),
  UNIQUE(property_id, date)
);

-- Configuration courte durée propre à un bien
CREATE TABLE IF NOT EXISTS short_rental_config (
  property_id           UUID PRIMARY KEY REFERENCES properties(id) ON DELETE CASCADE,
  min_nights            INT NOT NULL DEFAULT 1,
  max_nights            INT NOT NULL DEFAULT 90,
  cleaning_fee          NUMERIC(14,2) NOT NULL DEFAULT 0,
  service_fee_pct       NUMERIC(5,2) NOT NULL DEFAULT 5.0,
  instant_book          BOOLEAN NOT NULL DEFAULT TRUE,
  check_in_time         VARCHAR(8) DEFAULT '15:00',
  check_out_time        VARCHAR(8) DEFAULT '11:00',
  max_guests            INT DEFAULT 4
);
