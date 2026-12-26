import dotenv from 'dotenv';
import path from 'node:path';
import { z } from 'zod';

// Local development loads the repository-root .env. Deployed environments should
// inject variables through the hosting platform; existing process values win.
dotenv.config({ path: path.resolve(process.cwd(), '../.env') });

const environmentSchema = z.object({
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  PORT: z.coerce.number().int().min(1).max(65535).default(4000),
  SERVICE_NAME: z.string().trim().min(1).max(80).default('afterfall-api-gateway'),
  LOG_LEVEL: z.enum(['fatal', 'error', 'warn', 'info', 'debug', 'trace', 'silent']).default('info'),
  DATABASE_URL: z.string().url(),
  REDIS_URL: z.string().url().default('redis://localhost:6379')
});

export const env = environmentSchema.parse(process.env);
