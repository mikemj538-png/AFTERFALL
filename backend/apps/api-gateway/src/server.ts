import express from 'express';
import helmet from 'helmet';
import { env } from '../../../packages/config/src/env.js';
import { pool } from '../../../packages/database/src/pool.js';
import { redis } from '../../../packages/cache/src/redis.js';
import { logger } from './logger.js';
import { healthRouter } from './routes/health.js';
import { identityRouter } from './routes/identity.js';

const app = express();

app.disable('x-powered-by');
app.use(helmet());
app.use(express.json({ limit: '256kb', strict: true }));
app.use((req, res, next) => {
  res.setHeader('X-Request-Id', req.header('x-request-id')?.slice(0, 128) ?? crypto.randomUUID());
  next();
});
app.use((req, res, next) => {
  const startedAt = process.hrtime.bigint();
  res.on('finish', () => {
    logger.info({
      method: req.method,
      path: req.path,
      statusCode: res.statusCode,
      durationMs: Number(process.hrtime.bigint() - startedAt) / 1_000_000
    }, 'HTTP request completed');
  });
  next();
});
app.use('/health', healthRouter);
app.use('/v1/identity', identityRouter);

app.use((err: unknown, _req: express.Request, res: express.Response, _next: express.NextFunction) => {
  logger.error({ err }, 'Unhandled request error');
  if (res.headersSent) return;
  res.status(500).json({
    error: { code: 'INTERNAL_ERROR', message: 'An unexpected error occurred.' }
  });
});

const server = app.listen(env.PORT, () => {
  logger.info({ port: env.PORT, service: env.SERVICE_NAME }, 'AFTERFALL API gateway listening');
});

let shuttingDown = false;
const shutdown = (signal: NodeJS.Signals) => {
  if (shuttingDown) return;
  shuttingDown = true;
  logger.info({ signal }, 'Graceful shutdown started');

  server.close((error) => {
    if (error) logger.error({ err: error }, 'HTTP server close failed');
    void Promise.allSettled([pool.end(), redis.quit()]).then((results) => {
      for (const result of results) {
        if (result.status === 'rejected') logger.error({ err: result.reason }, 'Dependency shutdown failed');
      }
      process.exitCode = error ? 1 : 0;
    });
  });

  setTimeout(() => {
    logger.error('Graceful shutdown timed out');
    process.exit(1);
  }, 10_000).unref();
};

process.on('SIGINT', shutdown);
process.on('SIGTERM', shutdown);
