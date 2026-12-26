import { Router, type Request, type Response } from 'express';
import { env } from '../../../../packages/config/src/env.js';
import { pool } from '../../../../packages/database/src/pool.js';
import { redis } from '../../../../packages/cache/src/redis.js';
import { logger } from '../logger.js';

export const healthRouter = Router();

healthRouter.get('/live', (_req, res) => {
  res.status(200).json({
    status: 'ok',
    service: env.SERVICE_NAME,
    timestamp: new Date().toISOString()
  });
});

const readinessHandler = async (_req: Request, res: Response) => {
  const dependencies = {
    postgres: 'unavailable',
    redis: 'unavailable'
  };

  try {
    await pool.query('SELECT 1');
    dependencies.postgres = 'ok';
  } catch (error) {
    logger.warn({ err: error }, 'PostgreSQL readiness check failed');
  }

  try {
    await redis.ping();
    dependencies.redis = 'ok';
  } catch (error) {
    logger.warn({ err: error }, 'Redis readiness check failed');
  }

  const healthy = dependencies.postgres === 'ok' && dependencies.redis === 'ok';
  res.status(healthy ? 200 : 503).json({
    status: healthy ? 'ok' : 'degraded',
    service: env.SERVICE_NAME,
    dependencies,
    timestamp: new Date().toISOString()
  });
};

healthRouter.get('/', readinessHandler);
healthRouter.get('/ready', readinessHandler);
