-- =====================================================================
-- LuxDar — Migration 005
-- Contraintes SQL, index et relations complémentaires.
-- Objectif: renforcer la base existante sans la recréer.
-- Idempotent PostgreSQL 15+.
-- =====================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ---------------------------------------------------------------------
-- Helpers idempotents
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION add_constraint_if_missing(
  p_table regclass,
  p_constraint_name text,
  p_definition text
) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conrelid = p_table
      AND conname = p_constraint_name
  ) THEN
    EXECUTE format('ALTER TABLE %s ADD CONSTRAINT %I %s', p_table, p_constraint_name, p_definition);
  END IF;
END $$;

-- ---------------------------------------------------------------------
-- Contraintes métier: utilisateurs / auth
-- ---------------------------------------------------------------------
SELECT add_constraint_if_missing('users', 'chk_users_email_format',
  'CHECK (email ~* ''^[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}$'') NOT VALID');
SELECT add_constraint_if_missing('users', 'chk_users_language',
  'CHECK (language IN (''fr'',''ar'',''en'')) NOT VALID');
SELECT add_constraint_if_missing('otp_codes', 'chk_otp_channel',
  'CHECK (channel IN (''email'',''sms'')) NOT VALID');
SELECT add_constraint_if_missing('otp_codes', 'chk_otp_purpose',
  'CHECK (purpose IN (''verify_email'',''verify_phone'',''reset_password'',''2fa'')) NOT VALID');
SELECT add_constraint_if_missing('otp_codes', 'chk_otp_dates',
  'CHECK (expires_at > created_at) NOT VALID');
SELECT add_constraint_if_missing('refresh_tokens', 'chk_refresh_token_dates',
  'CHECK (expires_at > created_at) NOT VALID');

-- ---------------------------------------------------------------------
-- Contraintes métier: géographie / biens
-- ---------------------------------------------------------------------
SELECT add_constraint_if_missing('cities', 'chk_cities_coordinates',
  'CHECK ((latitude IS NULL OR latitude BETWEEN -90 AND 90) AND (longitude IS NULL OR longitude BETWEEN -180 AND 180)) NOT VALID');
SELECT add_constraint_if_missing('neighborhoods', 'chk_neighborhoods_coordinates',
  'CHECK ((latitude IS NULL OR latitude BETWEEN -90 AND 90) AND (longitude IS NULL OR longitude BETWEEN -180 AND 180)) NOT VALID');
SELECT add_constraint_if_missing('agents', 'chk_agents_rating',
  'CHECK (rating BETWEEN 0 AND 5) NOT VALID');
SELECT add_constraint_if_missing('agents', 'chk_agents_total_reviews',
  'CHECK (total_reviews >= 0) NOT VALID');
SELECT add_constraint_if_missing('properties', 'chk_properties_price_positive',
  'CHECK (price >= 0) NOT VALID');
SELECT add_constraint_if_missing('properties', 'chk_properties_currency_mad',
  'CHECK (currency = ''MAD'') NOT VALID');
SELECT add_constraint_if_missing('properties', 'chk_properties_surface_positive',
  'CHECK (surface_m2 IS NULL OR surface_m2 > 0) NOT VALID');
SELECT add_constraint_if_missing('properties', 'chk_properties_rooms_positive',
  'CHECK (rooms >= 0 AND bedrooms >= 0 AND bathrooms >= 0) NOT VALID');
SELECT add_constraint_if_missing('properties', 'chk_properties_coordinates',
  'CHECK ((latitude IS NULL OR latitude BETWEEN -90 AND 90) AND (longitude IS NULL OR longitude BETWEEN -180 AND 180)) NOT VALID');
SELECT add_constraint_if_missing('properties', 'chk_properties_counts',
  'CHECK (views_count >= 0 AND favorites_count >= 0 AND reviews_count >= 0 AND rating BETWEEN 0 AND 5) NOT VALID');
SELECT add_constraint_if_missing('property_images', 'chk_property_images_position',
  'CHECK (position >= 0) NOT VALID');

-- ---------------------------------------------------------------------
-- Contraintes métier: réservations / visites / favoris / avis / messages
-- ---------------------------------------------------------------------
SELECT add_constraint_if_missing('bookings', 'chk_bookings_dates',
  'CHECK (check_out > check_in) NOT VALID');
SELECT add_constraint_if_missing('bookings', 'chk_bookings_guests',
  'CHECK (guests > 0) NOT VALID');
SELECT add_constraint_if_missing('bookings', 'chk_bookings_total_amount',
  'CHECK (total_amount >= 0) NOT VALID');
SELECT add_constraint_if_missing('visit_requests', 'chk_visit_requests_requested_at',
  'CHECK (requested_at >= created_at - INTERVAL ''1 day'') NOT VALID');
SELECT add_constraint_if_missing('favorite_lists', 'uq_favorite_lists_user_name',
  'UNIQUE (user_id, name)');
SELECT add_constraint_if_missing('reviews', 'chk_reviews_details_rating',
  'CHECK ((cleanliness IS NULL OR cleanliness BETWEEN 0 AND 5) AND (location IS NULL OR location BETWEEN 0 AND 5) AND (communication IS NULL OR communication BETWEEN 0 AND 5) AND (value IS NULL OR value BETWEEN 0 AND 5)) NOT VALID');
SELECT add_constraint_if_missing('messages', 'chk_messages_content',
  'CHECK (body IS NOT NULL OR attachment_url IS NOT NULL) NOT VALID');
SELECT add_constraint_if_missing('payments', 'chk_payments_amount',
  'CHECK (amount >= 0) NOT VALID');
SELECT add_constraint_if_missing('payments', 'chk_payments_currency_mad',
  'CHECK (currency = ''MAD'') NOT VALID');
SELECT add_constraint_if_missing('invoices', 'chk_invoices_amount',
  'CHECK (amount >= 0) NOT VALID');
SELECT add_constraint_if_missing('invoices', 'chk_invoices_currency_mad',
  'CHECK (currency = ''MAD'') NOT VALID');

-- ---------------------------------------------------------------------
-- Index complémentaires pour API, filtres, jointures et performance.
-- ---------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_users_role_active ON users(role, is_active);
CREATE INDEX IF NOT EXISTS idx_users_email_lower ON users(LOWER(email));
CREATE INDEX IF NOT EXISTS idx_otp_codes_expires ON otp_codes(expires_at) WHERE consumed_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_refresh_tokens_active ON refresh_tokens(user_id, expires_at) WHERE revoked_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_neighborhoods_city_name ON neighborhoods(city_id, name);
CREATE INDEX IF NOT EXISTS idx_agents_verified_rating ON agents(is_verified, rating DESC);
CREATE INDEX IF NOT EXISTS idx_properties_agent ON properties(agent_id);
CREATE INDEX IF NOT EXISTS idx_properties_owner ON properties(owner_id);
CREATE INDEX IF NOT EXISTS idx_properties_city_status_price ON properties(city_id, status, price);
CREATE INDEX IF NOT EXISTS idx_properties_transaction_status ON properties(transaction_type, status);
CREATE INDEX IF NOT EXISTS idx_properties_published ON properties(published_at DESC) WHERE status = 'available';
CREATE INDEX IF NOT EXISTS idx_property_images_cover ON property_images(property_id) WHERE is_cover = TRUE;
CREATE INDEX IF NOT EXISTS idx_property_features_feature ON property_features(feature_id);

CREATE INDEX IF NOT EXISTS idx_bookings_property_dates ON bookings(property_id, check_in, check_out);
CREATE INDEX IF NOT EXISTS idx_bookings_client_status ON bookings(client_id, status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_visit_requests_property_status ON visit_requests(property_id, status, requested_at DESC);
CREATE INDEX IF NOT EXISTS idx_favorites_property ON favorites(property_id);
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_indexes WHERE indexname = 'ux_favorite_lists_one_default')
     AND NOT EXISTS (SELECT 1 FROM favorite_lists WHERE is_default = TRUE GROUP BY user_id HAVING COUNT(*) > 1) THEN
    CREATE UNIQUE INDEX ux_favorite_lists_one_default ON favorite_lists(user_id) WHERE is_default = TRUE;
  END IF;
END $$;
CREATE INDEX IF NOT EXISTS idx_reviews_property_created ON reviews(property_id, created_at DESC);
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_indexes WHERE indexname = 'ux_reviews_one_user_property')
     AND NOT EXISTS (SELECT 1 FROM reviews GROUP BY property_id, author_id HAVING COUNT(*) > 1) THEN
    CREATE UNIQUE INDEX ux_reviews_one_user_property ON reviews(property_id, author_id);
  END IF;
END $$;
CREATE INDEX IF NOT EXISTS idx_conversations_client ON conversations(client_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_conversations_agent ON conversations(agent_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_messages_sender ON messages(sender_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_payments_user_status ON payments(user_id, status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_notifications_user_created ON notifications(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_documents_owner_kind ON documents(owner_id, kind, created_at DESC);

-- Extension trigram facultative pour recherche textuelle rapide.
CREATE EXTENSION IF NOT EXISTS pg_trgm;
CREATE INDEX IF NOT EXISTS idx_properties_title_trgm ON properties USING gin (title gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_properties_description_trgm ON properties USING gin (description gin_trgm_ops);

-- Nettoyage helper, le schéma final reste propre.
DROP FUNCTION IF EXISTS add_constraint_if_missing(regclass, text, text);
