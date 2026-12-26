import { Router } from 'express';
import { pool } from '../../../../packages/database/src/pool.js';
import { redis } from '../../../../packages/cache/src/redis.js';
export const healthRouter = Router();
healthRouter.get('/', async (_req, res) => {
    let database = 'unavailable';
    let cache = 'unavailable';
    try {
        await pool.query('SELECT 1');
        database = 'ok';
    }
    catch (error) {
        console.error('PostgreSQL health check failed:', error);
    }
    try {
        await redis.ping();
        cache = 'ok';
    }
    catch (error) {
        console.error('Redis health check failed:', error);
    }
    const healthy = database === 'ok' && cache === 'ok';
    res.status(healthy ? 200 : 503).json({
        status: healthy ? 'ok' : 'degraded',
        service: process.env.SERVICE_NAME ?? 'afterfall-api-gateway',
        dependencies: {
            postgres: database,
            redis: cache
        },
        timestamp: new Date().toISOString()
    });
});
