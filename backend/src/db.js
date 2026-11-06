const { Pool, types } = require('pg');
const { databaseUrl } = require('./config');

types.setTypeParser(1082, (v) => v);             // DATE    -> 'YYYY-MM-DD' (no timezone shifts)
types.setTypeParser(1700, (v) => parseFloat(v)); // NUMERIC -> number

if (!databaseUrl) throw new Error('DATABASE_URL is not set');

// Fail fast with a clear error instead of hanging forever when the DB is unreachable.
// Set DATABASE_SSL=true for hosts that require TLS (e.g. a managed DB's external URL).
const pool = new Pool({
  connectionString: databaseUrl,
  connectionTimeoutMillis: 15000,
  ssl: process.env.DATABASE_SSL === 'true' ? { rejectUnauthorized: false } : undefined,
});

async function withTx(fn) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const result = await fn(client);
    await client.query('COMMIT');
    return result;
  } catch (err) {
    await client.query('ROLLBACK').catch(() => {});
    throw err;
  } finally {
    client.release();
  }
}

module.exports = { pool, query: (text, params) => pool.query(text, params), withTx };
