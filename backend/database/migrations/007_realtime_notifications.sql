-- Phase temps reel LuxDar : notifications, favoris avances, avis utilisateurs.
-- Idempotent : ne recrée pas la base.

ALTER TABLE favorites
  ADD COLUMN IF NOT EXISTS note TEXT,
  ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT now();

CREATE INDEX IF NOT EXISTS idx_favorites_list_created ON favorites(list_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_favorites_user_updated ON favorites(user_id, updated_at DESC);

CREATE INDEX IF NOT EXISTS idx_messages_conversation_created ON messages(conversation_id, created_at ASC);
CREATE INDEX IF NOT EXISTS idx_messages_unread_by_sender ON messages(conversation_id, sender_id, read_at);

CREATE INDEX IF NOT EXISTS idx_notifications_user_created_desc ON notifications(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_notifications_unread_created ON notifications(user_id, created_at DESC) WHERE read_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_reviews_author_created ON reviews(author_id, created_at DESC);

-- Compatibilite si le type ENUM notification_type ne contient pas encore ces valeurs.
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_type WHERE typname='notification_type') THEN
    BEGIN ALTER TYPE notification_type ADD VALUE IF NOT EXISTS 'favorite'; EXCEPTION WHEN duplicate_object THEN NULL; END;
    BEGIN ALTER TYPE notification_type ADD VALUE IF NOT EXISTS 'review'; EXCEPTION WHEN duplicate_object THEN NULL; END;
  END IF;
END $$;
