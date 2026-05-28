-- =====================================================================
-- LuxDar — Paiements Stripe, recus PDF, historique paiements
-- Migration idempotente : ne recree pas la base.
-- =====================================================================

ALTER TABLE payments
  ADD COLUMN IF NOT EXISTS stripe_payment_intent_id VARCHAR(190),
  ADD COLUMN IF NOT EXISTS stripe_client_secret TEXT,
  ADD COLUMN IF NOT EXISTS paid_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS failure_reason TEXT;

CREATE INDEX IF NOT EXISTS idx_payments_booking_status ON payments(booking_id, status);
CREATE INDEX IF NOT EXISTS idx_payments_user_created ON payments(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_payments_stripe_intent ON payments(stripe_payment_intent_id);
CREATE INDEX IF NOT EXISTS idx_payments_paid_at ON payments(paid_at DESC) WHERE paid_at IS NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS uq_payments_one_success_per_booking
  ON payments(booking_id)
  WHERE status = 'succeeded' AND booking_id IS NOT NULL;

ALTER TABLE invoices
  ADD COLUMN IF NOT EXISTS receipt_type VARCHAR(30) DEFAULT 'reservation_payment';

CREATE INDEX IF NOT EXISTS idx_invoices_payment ON invoices(payment_id);
CREATE INDEX IF NOT EXISTS idx_invoices_issued ON invoices(issued_at DESC);
