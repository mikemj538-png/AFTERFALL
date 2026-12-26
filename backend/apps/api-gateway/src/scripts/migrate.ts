import { logger } from '../logger.js';
import { runMigrations } from '../../../../packages/database/src/migrate.js';

try {
  await runMigrations();
  logger.info('Database migrations completed');
} catch (error) {
  logger.error({ err: error }, 'Database migrations failed');
  process.exitCode = 1;
}
