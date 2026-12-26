import { Router } from 'express';
import { pool } from '../../../../packages/database/src/pool.js';
import { redis } from '../../../../packages/cache/src/redis.js';
import { logger } from '../logger.js';

export const healthRouter = Router();

healthRouter.get('/', async (_req, res) => {
  const dependencies = {
    postgres: 'unavailable',
    redis: 'unavailable'
  };

  try {
    await pool.query('SELECT 1');
    dependencies.postgres = 'ok';
  } catch (error) {
    logger.warn({ err: error }, 'PostgreSQL health check failed');
  }

  try {
    await redis.ping();
    dependencies.redis = 'ok';
  } catch (error) {
    logger.warn({ err: error }, 'Redis health check failed');
  }

  const healthy = dependencies.postgres === 'ok' && dependencies.redis === 'ok';
  res.status(healthy ? 200 : 503).json({
    status: healthy ? 'ok' : 'degraded',
    service: process.env.SERVICE_NAME ?? 'afterfall-api-gateway',
    dependencies,
    timestamp: new Date().toISOString()
  });
});
