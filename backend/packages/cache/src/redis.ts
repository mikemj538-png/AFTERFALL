import { Redis } from 'ioredis';
import { env } from '../../config/src/env.js';

export const redis = new Redis(env.REDIS_URL, {
  lazyConnect: true,
  maxRetriesPerRequest: 1,
  connectTimeout: 5000,
  enableReadyCheck: true
});
