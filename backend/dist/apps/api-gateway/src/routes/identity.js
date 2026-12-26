import { Router } from 'express';
import { z } from 'zod';
export const identityRouter = Router();
const registerSchema = z.object({
    displayName: z.string().trim().min(3).max(24).regex(/^[a-zA-Z0-9_-]+$/),
    region: z.enum(['sa-east', 'na-east', 'eu-west', 'ap-southeast'])
});
// Phase 1 contract stub only. Real registration must be backed by a verified
// identity provider and transactional account creation before public launch.
identityRouter.post('/registration-intent', (req, res) => {
    const parsed = registerSchema.safeParse(req.body);
    if (!parsed.success) {
        return res.status(400).json({
            error: { code: 'VALIDATION_ERROR', message: 'Invalid registration request.', details: parsed.error.flatten() }
        });
    }
    return res.status(202).json({
        status: 'accepted',
        note: 'Registration intent contract validated. Identity provider integration is not enabled in Phase 1.',
        requestedRegion: parsed.data.region
    });
});
