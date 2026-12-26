import { Router } from 'express';
import { registrationIntentSchema } from '../../../../packages/contracts/src/identity.js';
import { createRateLimit } from '../middleware/rate-limit.js';

export const identityRouter = Router();

// Contract-only endpoint. This validates the requested profile but does not
// create an account or authenticate a player until an identity provider is integrated.
identityRouter.post('/registration-intent', createRateLimit({
  keyPrefix: 'identity-registration-intent',
  maxRequests: 8,
  windowSeconds: 60
}), (req, res) => {
  const parsed = registrationIntentSchema.safeParse(req.body);
  if (!parsed.success) {
    return res.status(400).json({
      error: {
        code: 'VALIDATION_ERROR',
        message: 'Invalid registration request.',
        details: parsed.error.flatten()
      }
    });
  }

  return res.status(202).json({
    status: 'accepted',
    note: 'Registration intent contract validated. Account creation is not enabled in Phase 1.',
    requestedRegion: parsed.data.region
  });
});
