-- External platform identities are stored as opaque provider subjects.
-- Access tokens and refresh tokens must never be stored in this table.
CREATE TABLE IF NOT EXISTS account_identities (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  account_id UUID NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
  provider TEXT NOT NULL
    CHECK (provider IN ('steam', 'epic', 'playstation', 'xbox')),
  provider_subject VARCHAR(255) NOT NULL
    CHECK (length(provider_subject) BETWEEN 1 AND 255),
  linked_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  last_authenticated_at TIMESTAMPTZ,
  UNIQUE (provider, provider_subject),
  UNIQUE (account_id, provider)
);

CREATE INDEX IF NOT EXISTS idx_account_identities_account
  ON account_identities(account_id);
