import type { PoolClient } from 'pg';
import { identityProviderSchema, registrationIntentSchema, type IdentityProvider, type RegistrationIntent } from '../../contracts/src/identity.js';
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

export type AccountRegistrationErrorCode =
  | 'DISPLAY_NAME_TAKEN'
  | 'IDENTITY_ALREADY_LINKED'
  | 'ACCOUNT_UNAVAILABLE';

export class AccountRegistrationError extends Error {
  constructor(public readonly code: AccountRegistrationErrorCode, message: string) {
    super(message);
    this.name = 'AccountRegistrationError';
  }
}

export interface RegisterVerifiedAccountInput extends RegistrationIntent {
  provider: IdentityProvider;
  providerSubject: string;
}

export interface RegisterVerifiedAccountResult extends RegistrationIntent {
  accountId: string;
  created: boolean;
}

/**
 * Creates an account only after a trusted provider adapter has verified the
 * provider credential and subject. Never call this with client-supplied claims.
 * Repeated verified callbacks for the same provider subject are idempotent.
 */
export async function registerAccountFromVerifiedIdentity(
  input: RegisterVerifiedAccountInput
): Promise<RegisterVerifiedAccountResult> {
  const profile = registrationIntentSchema.parse({
    displayName: input.displayName,
    region: input.region
  });
  const provider = identityProviderSchema.parse(input.provider);
  const providerSubject = input.providerSubject.trim();
  if (providerSubject.length < 1 || providerSubject.length > 255) {
    throw new TypeError('Provider subject must contain 1 to 255 characters.');
  }

  const client: PoolClient = await pool.connect();
  try {
    await client.query('BEGIN');
    await client.query(
      "SELECT pg_advisory_xact_lock(hashtextextended($1, 0))",
      [`afterfall:register:${provider}:${providerSubject}`]
    );

    const existing = await client.query<{
      account_id: string;
      status: string;
      display_name: string;
      preferred_region: RegistrationIntent['region'];
    }>(
      `SELECT a.id AS account_id, a.status, p.display_name, p.preferred_region
       FROM account_identities i
       JOIN accounts a ON a.id = i.account_id
       JOIN player_profiles p ON p.account_id = a.id
       WHERE i.provider = $1 AND i.provider_subject = $2
       FOR UPDATE OF a`,
      [provider, providerSubject]
    );

    const existingAccount = existing.rows[0];
    if (existingAccount) {
      if (!['pending', 'active'].includes(existingAccount.status)) {
        throw new AccountRegistrationError(
          'ACCOUNT_UNAVAILABLE',
          'This account cannot be used.'
        );
      }
      await client.query('COMMIT');
      return {
        accountId: existingAccount.account_id,
        displayName: existingAccount.display_name,
        region: existingAccount.preferred_region,
        created: false
      };
    }

    const account = await client.query<{ id: string }>(
      'INSERT INTO accounts DEFAULT VALUES RETURNING id'
    );
    const createdAccount = account.rows[0];
    if (!createdAccount) throw new Error('Account insert did not return an identifier.');

    await client.query(
      'INSERT INTO player_profiles (account_id, display_name, preferred_region) VALUES ($1, $2, $3)',
      [createdAccount.id, profile.displayName, profile.region]
    );

    const identity = await client.query<{ id: string }>(
      `INSERT INTO account_identities (account_id, provider, provider_subject)
       VALUES ($1, $2, $3)
       RETURNING id`,
      [createdAccount.id, provider, providerSubject]
    );
    const createdIdentity = identity.rows[0];
    if (!createdIdentity) throw new Error('Identity insert did not return an identifier.');

    await client.query(
      `INSERT INTO audit_events (actor_account_id, event_type, target_type, target_id, metadata)
       VALUES ($1, 'account.created', 'account', $2, $3::jsonb)`,
      [createdAccount.id, createdAccount.id, JSON.stringify({ provider, preferredRegion: profile.region })]
    );

    await client.query('COMMIT');
    return {
      accountId: createdAccount.id,
      displayName: profile.displayName,
      region: profile.region,
      created: true
    };
  } catch (error) {
    await client.query('ROLLBACK');
    if (isUniqueViolation(error)) {
      const constraint = typeof error === 'object' && error !== null && 'constraint' in error
        ? error.constraint : undefined;
      if (constraint === 'player_profiles_display_name_key') {
        throw new AccountRegistrationError(
          'DISPLAY_NAME_TAKEN',
          'That display name is already in use.'
        );
      }
      throw new AccountRegistrationError(
        'IDENTITY_ALREADY_LINKED',
        'This provider identity is already associated with an account.'
      );
    }
    throw error;
  } finally {
    client.release();
  }
}
