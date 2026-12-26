import pg from 'pg';
import { env } from '../../config/src/env.js';

const { Pool } = pg;

export const pool = new Pool({
  connectionString: env.DATABASE_URL,
  max: 10,
  idleTimeoutMillis: 30_000,
  connectionTimeoutMillis: 5_000,
  application_name: 'afterfall-api-gateway'
});

pool.on('error', (error) => {
  // Idle-client errors are logged without exposing connection credentials.
  process.stderr.write(`PostgreSQL pool error: ${error.message}\n`);
});
