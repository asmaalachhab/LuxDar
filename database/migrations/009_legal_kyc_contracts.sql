-- Phase legale LuxDar : KYC, signatures, QR verification.
-- Migration idempotente : elle complete les tables existantes sans recreer la base.

ALTER TABLE documents ADD COLUMN IF NOT EXISTS status VARCHAR(30) NOT NULL DEFAULT 'pending';
ALTER TABLE documents ADD COLUMN IF NOT EXISTS verified_at TIMESTAMPTZ;
ALTER TABLE documents ADD COLUMN IF NOT EXISTS verified_by UUID REFERENCES users(id) ON DELETE SET NULL;
ALTER TABLE documents ADD COLUMN IF NOT EXISTS signature_hash VARCHAR(128);
ALTER TABLE documents ADD COLUMN IF NOT EXISTS verification_code VARCHAR(80);
ALTER TABLE documents ADD COLUMN IF NOT EXISTS qr_url TEXT;
ALTER TABLE documents ADD COLUMN IF NOT EXISTS metadata JSONB NOT NULL DEFAULT '{}'::jsonb;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'chk_documents_kind_legal') THEN
    ALTER TABLE documents ADD CONSTRAINT chk_documents_kind_legal
      CHECK (kind IN ('cin','passport','income','title','contract','signature','other'));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'chk_documents_status_legal') THEN
    ALTER TABLE documents ADD CONSTRAINT chk_documents_status_legal
      CHECK (status IN ('pending','submitted','approved','rejected','signed'));
  END IF;
END $$;

CREATE TABLE IF NOT EXISTS kyc_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  status VARCHAR(30) NOT NULL DEFAULT 'submitted' CHECK (status IN ('submitted','approved','rejected')),
  submitted_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  reviewed_at TIMESTAMPTZ,
  reviewed_by UUID REFERENCES users(id) ON DELETE SET NULL,
  note TEXT
);

CREATE TABLE IF NOT EXISTS contract_signatures (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  document_id UUID NOT NULL REFERENCES documents(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  related_type VARCHAR(40) NOT NULL,
  related_id UUID,
  signature_name VARCHAR(160) NOT NULL,
  signature_hash VARCHAR(128) NOT NULL UNIQUE,
  verification_code VARCHAR(80) NOT NULL UNIQUE,
  signed_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  ip_address INET,
  user_agent TEXT
);

CREATE INDEX IF NOT EXISTS idx_documents_legal_status ON documents(owner_id, kind, status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_documents_verification_code ON documents(verification_code);
CREATE INDEX IF NOT EXISTS idx_kyc_requests_user_status ON kyc_requests(user_id, status, submitted_at DESC);
CREATE INDEX IF NOT EXISTS idx_contract_signatures_user ON contract_signatures(user_id, signed_at DESC);
