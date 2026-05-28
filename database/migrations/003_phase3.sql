-- =====================================================================
-- LuxDar Phase 3 — paiements + factures
-- =====================================================================

CREATE TABLE IF NOT EXISTS invoices (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  payment_id   UUID REFERENCES payments(id) ON DELETE SET NULL,
  user_id      UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  booking_id   UUID REFERENCES bookings(id) ON DELETE SET NULL,
  number       VARCHAR(40) UNIQUE NOT NULL,
  amount       NUMERIC(14,2) NOT NULL,
  currency     VARCHAR(3) NOT NULL DEFAULT 'MAD',
  pdf_url      TEXT,
  issued_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_invoices_user ON invoices(user_id, issued_at DESC);
