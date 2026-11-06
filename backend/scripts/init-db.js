const fs = require('fs');
const path = require('path');
const { pool } = require('../src/db');

(async () => {
  const host = (process.env.DATABASE_URL || '').replace(/^.*@/, '').replace(/\/.*$/, '');
  console.log(`Connecting to database at ${host || '(DATABASE_URL not set)'}...`);
  await pool.query('SELECT 1');
  console.log('Connected. Applying schema...');
  await pool.query(fs.readFileSync(path.join(__dirname, '..', 'schema.sql'), 'utf8'));
  console.log('Schema ready.');
  await pool.end();
})().catch((e) => { console.error(e); process.exit(1); });
