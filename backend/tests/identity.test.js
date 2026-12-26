import test from 'node:test';
import assert from 'node:assert/strict';
import { registrationIntentSchema, identityProviderSchema } from '../dist/packages/contracts/src/identity.js';

test('accepts a valid registration intent', () => {
  const result = registrationIntentSchema.safeParse({
    displayName: 'Wanderer_2042',
    region: 'sa-east'
  });

  assert.equal(result.success, true);
});

test('trims display names before validation', () => {
  const result = registrationIntentSchema.safeParse({
    displayName: '  Wanderer  ',
    region: 'sa-east'
  });

  assert.equal(result.success, true);
  if (result.success) assert.equal(result.data.displayName, 'Wanderer');
});

test('rejects invalid display names', () => {
  for (const displayName of ['ab', 'name with spaces', 'name!']) {
    assert.equal(registrationIntentSchema.safeParse({
      displayName,
      region: 'sa-east'
    }).success, false);
  }
});

test('rejects unsupported regions', () => {
  assert.equal(registrationIntentSchema.safeParse({
    displayName: 'Wanderer',
    region: 'moon-base'
  }).success, false);
});

test('accepts only supported platform identity providers', () => {
  for (const provider of ['steam', 'epic', 'playstation', 'xbox']) {
    assert.equal(identityProviderSchema.safeParse(provider).success, true);
  }
  assert.equal(identityProviderSchema.safeParse('unknown-provider').success, false);
});
