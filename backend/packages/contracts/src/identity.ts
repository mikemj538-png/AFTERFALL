import { z } from 'zod';
import { REGIONS } from './regions.js';

export const registrationIntentSchema = z.object({
  displayName: z.string().trim().min(3).max(24).regex(/^[a-zA-Z0-9_-]+$/),
  region: z.enum(REGIONS)
});

export type RegistrationIntent = z.infer<typeof registrationIntentSchema>;

export const identityProviderSchema = z.enum(['steam', 'epic', 'playstation', 'xbox']);
export type IdentityProvider = z.infer<typeof identityProviderSchema>;
