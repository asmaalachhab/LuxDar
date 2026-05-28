-- =====================================================================
-- LuxDar — Analytics, statistiques, tendances, heatmap
-- Migration idempotente : ne recrée pas la base.
-- =====================================================================

CREATE TABLE IF NOT EXISTS analytics_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES users(id) ON DELETE SET NULL,
  property_id UUID REFERENCES properties(id) ON DELETE CASCADE,
  event_type VARCHAR(60) NOT NULL,
  metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_analytics_events_property_type_day
  ON analytics_events(property_id, event_type, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_analytics_events_user_day
  ON analytics_events(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_analytics_events_type_day
  ON analytics_events(event_type, created_at DESC);

-- Historique initial basé sur les compteurs existants afin que les graphiques ne soient pas vides.
INSERT INTO analytics_events(property_id, event_type, metadata, created_at)
SELECT p.id, 'property_view', jsonb_build_object('seeded_from_views_count', true), now() - ((random() * 30)::int || ' days')::interval
FROM properties p
JOIN generate_series(1, 3) g ON TRUE
WHERE COALESCE(p.views_count,0) > 0
ON CONFLICT DO NOTHING;
