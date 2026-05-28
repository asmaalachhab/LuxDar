-- =====================================================================
-- LuxDar — Assistant IA + recommandations + CRM leads
-- Migration idempotente, sans recréer la base existante.
-- =====================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

CREATE TABLE IF NOT EXISTS ai_recommendations (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id       UUID REFERENCES users(id) ON DELETE SET NULL,
  prompt        TEXT,
  filters       JSONB NOT NULL DEFAULT '{}'::jsonb,
  property_ids  UUID[] NOT NULL DEFAULT ARRAY[]::UUID[],
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_ai_recommendations_user ON ai_recommendations(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_ai_recommendations_filters ON ai_recommendations USING GIN(filters);

CREATE TABLE IF NOT EXISTS crm_leads (
  id                 UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  client_id          UUID REFERENCES users(id) ON DELETE SET NULL,
  assigned_agent_id  UUID REFERENCES agents(id) ON DELETE SET NULL,
  source             VARCHAR(40) NOT NULL DEFAULT 'ai_assistant',
  query_text         TEXT,
  filters            JSONB NOT NULL DEFAULT '{}'::jsonb,
  budget_max         NUMERIC(14,2),
  city               VARCHAR(120),
  status             VARCHAR(30) NOT NULL DEFAULT 'new',
  priority           VARCHAR(20) NOT NULL DEFAULT 'normal',
  note               TEXT,
  created_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at         TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_crm_leads_client ON crm_leads(client_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_crm_leads_agent ON crm_leads(assigned_agent_id, status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_crm_leads_filters ON crm_leads USING GIN(filters);

CREATE TABLE IF NOT EXISTS client_attributions (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  client_id   UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  agent_id    UUID NOT NULL REFERENCES agents(id) ON DELETE CASCADE,
  lead_id     UUID REFERENCES crm_leads(id) ON DELETE SET NULL,
  reason      TEXT,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE(client_id, agent_id)
);
CREATE INDEX IF NOT EXISTS idx_client_attributions_agent ON client_attributions(agent_id, created_at DESC);

DROP TRIGGER IF EXISTS trg_crm_leads_updated ON crm_leads;
CREATE TRIGGER trg_crm_leads_updated BEFORE UPDATE ON crm_leads
FOR EACH ROW EXECUTE FUNCTION set_updated_at();

DROP TRIGGER IF EXISTS trg_client_attributions_updated ON client_attributions;
CREATE TRIGGER trg_client_attributions_updated BEFORE UPDATE ON client_attributions
FOR EACH ROW EXECUTE FUNCTION set_updated_at();
