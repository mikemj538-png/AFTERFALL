import { createHash } from 'node:crypto';
import type { RequestHandler } from 'express';
import { redis } from '../../../../packages/cache/src/redis.js';
import { logger } from '../logger.js';

export interface RateLimitOptions {
  keyPrefix: string;
  maxRequests: number;
  windowSeconds: number;
}

const incrementWindowScript = `
  local count = redis.call('INCR', KEYS[1])
  if count == 1 then
    redis.call('EXPIRE', KEYS[1], ARGV[1])
  end
  local ttl = redis.call('TTL', KEYS[1])
  return { count, ttl }
`;

export function createRateLimit(options: RateLimitOptions): RequestHandler {
  if (!/^[a-zA-Z0-9:_-]{1,80}$/.test(options.keyPrefix)) {
    throw new Error('Invalid rate-limit key prefix.');
  }
  if (!Number.isInteger(options.maxRequests) || options.maxRequests < 1) {
    throw new Error('maxRequests must be a positive integer.');
  }
  if (!Number.isInteger(options.windowSeconds) || options.windowSeconds < 1) {
    throw new Error('windowSeconds must be a positive integer.');
  }

  return (req, res, next) => {
    const address = req.ip || req.socket.remoteAddress || 'unknown';
    const addressHash = createHash('sha256').update(address).digest('hex');
    const key = `rate-limit:${options.keyPrefix}:${addressHash}`;

    void redis.eval(incrementWindowScript, 1, key, String(options.windowSeconds))
      .then((result) => {
        const [count, ttl] = result as [number, number];
        const remaining = Math.max(0, options.maxRequests - count);
        res.setHeader('RateLimit-Limit', options.maxRequests);
        res.setHeader('RateLimit-Remaining', remaining);
        res.setHeader('RateLimit-Reset', Math.max(0, ttl));

        if (count > options.maxRequests) {
          res.setHeader('Retry-After', Math.max(1, ttl));
          return res.status(429).json({
            error: {
              code: 'RATE_LIMITED',
              message: 'Too many requests. Please try again later.'
            }
          });
        }

        return next();
      })
      .catch((error: unknown) => {
        logger.error({ err: error }, 'Rate-limit storage unavailable');
        res.status(503).json({
          error: {
            code: 'SERVICE_UNAVAILABLE',
            message: 'This endpoint is temporarily unavailable.'
          }
        });
      });
  };
}
