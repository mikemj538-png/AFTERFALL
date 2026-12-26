import dotenv from 'dotenv';
import path from 'node:path';
import pg from 'pg';
const envPath = path.resolve(process.cwd(), '../.env');
const envResult = dotenv.config({ path: envPath, override: true });
if (envResult.error) {
    throw envResult.error;
}
const connectionString = process.env.DATABASE_URL;
if (!connectionString) {
    throw new Error('DATABASE_URL was not loaded from ' + envPath);
}
console.log('AFTERFALL database configuration loaded from:', envPath);
console.log('DATABASE_URL present:', Boolean(connectionString));
const { Pool } = pg;
export const pool = new Pool({
    connectionString,
    max: 10,
    idleTimeoutMillis: 30_000,
    connectionTimeoutMillis: 5_000
});
