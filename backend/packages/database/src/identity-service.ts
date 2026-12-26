import type { PoolClient } from 'pg';
import type { IdentityProvider } from '../../contracts/src/identity.js';
import { pool } from './pool.js';

export type IdentityLinkErrorCode =
  | 'ACCOUNT_NOT_FOUND'
  | 'ACCOUNT_UNAVAILABLE'
  | 'IDENTITY_ALREADY_LINKED'
  | 'PROVIDER_ALREADY_LINKED';

export class IdentityLinkError extends Error {
  constructor(public readonly code: IdentityLinkErrorCode, message: string) {
    super(message);
    this.name = 'IdentityLinkError';
  }
}

export interface LinkExternalIdentityInput {
  accountId: string;
  provider: IdentityProvider;
  providerSubject: string;
}

export interface LinkExternalIdentityResult {
  identityId: string;
  created: boolean;
}

function isUniqueViolation(error: unknown): boolean {
  return typeof error === 'object' && error !== null &&
    'code' in error && error.code === '23505';
}

/**
 * Links an identity only after a trusted provider adapter has verified its
 * credential and subject. Never call this with client-supplied claims.
 */
export async function linkExternalIdentity(
  input: LinkExternalIdentityInput
): Promise<LinkExternalIdentityResult> {
  const providerSubject = input.providerSubject.trim();
  if (providerSubject.length < 1 || providerSubject.length > 255) {
    throw new TypeError('Provider subject must contain 1 to 255 characters.');
  }

  const client: PoolClient = await pool.connect();
  try {
    await client.query('BEGIN');

    const account = await client.query<{ status: string }>(
      'SELECT status FROM accounts WHERE id = $1 FOR UPDATE',
      [input.accountId]
    );
    const accountStatus = account.rows[0]?.status;
    if (!accountStatus) {
      throw new IdentityLinkError('ACCOUNT_NOT_FOUND', 'Account does not exist.');
    }
    if (!['pending', 'active'].includes(accountStatus)) {
      throw new IdentityLinkError('ACCOUNT_UNAVAILABLE', 'Account cannot link identities.');
    }

    const providerLink = await client.query<{ id: string; provider_subject: string }>(
      'SELECT id, provider_subject FROM account_identities WHERE account_id = $1 AND provider = $2',
      [input.accountId, input.provider]
    );
    const existingProviderLink = providerLink.rows[0];
    if (existingProviderLink) {
      if (existingProviderLink.provider_subject === providerSubject) {
        await client.query('COMMIT');
        return { identityId: existingProviderLink.id, created: false };
      }
      throw new IdentityLinkError(
        'PROVIDER_ALREADY_LINKED',
        'This account already has an identity linked for that provider.'
      );
    }

    const subjectOwner = await client.query<{ account_id: string }>(
      'SELECT account_id FROM account_identities WHERE provider = $1 AND provider_subject = $2',
      [input.provider, providerSubject]
    );
    if (subjectOwner.rowCount) {
      throw new IdentityLinkError(
        'IDENTITY_ALREADY_LINKED',
        'This provider identity is already linked to another account.'
      );
    }

    const inserted = await client.query<{ id: string }>(
      `INSERT INTO account_identities (account_id, provider, provider_subject)
       VALUES ($1, $2, $3)
       RETURNING id`,
      [input.accountId, input.provider, providerSubject]
    );
    const insertedIdentity = inserted.rows[0];
    if (!insertedIdentity) throw new Error('Identity insert did not return an identifier.');
    const identityId = insertedIdentity.id;

    await client.query(
      `INSERT INTO audit_events (actor_account_id, event_type, target_type, target_id, metadata)
       VALUES ($1, 'identity.linked', 'account_identity', $2, $3::jsonb)`,
      [input.accountId, identityId, JSON.stringify({ provider: input.provider })]
    );

    await client.query('COMMIT');
    return { identityId, created: true };
  } catch (error) {
    await client.query('ROLLBACK');
    if (isUniqueViolation(error)) {
      throw new IdentityLinkError(
        'IDENTITY_ALREADY_LINKED',
        'The provider identity or account provider slot is already in use.'
      );
    }
    throw error;
  } finally {
    client.release();
  }
}
