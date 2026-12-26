import dotenv from 'dotenv';
import path from 'node:path';

dotenv.config({
  path: path.resolve(process.cwd(), '../.env')
});
import express from 'express';
import helmet from 'helmet';
import pino from 'pino';
import { pinoHttp } from 'pino-http';
import { z } from 'zod';
import { healthRouter } from './routes/health.js';
import { identityRouter } from './routes/identity.js';

const logger = pino({ level: process.env.LOG_LEVEL ?? 'info' });
const app = express();

app.disable('x-powered-by');
app.use(helmet());
app.use(express.json({ limit: '256kb' }));
app.use(pinoHttp({ logger }));
app.use('/health', healthRouter);
app.use('/v1/identity', identityRouter);

app.use((err: unknown, _req: express.Request, res: express.Response, _next: express.NextFunction) => {
  logger.error({ err }, 'Unhandled request error');
  res.status(500).json({ error: { code: 'INTERNAL_ERROR', message: 'An unexpected error occurred.' } });
});

const portSchema = z.coerce.number().int().min(1).max(65535).default(4000);
const port = portSchema.parse(process.env.PORT);
app.listen(port, () => logger.info({ port }, 'AFTERFALL API gateway listening'));
