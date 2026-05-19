const { Pool } = require('pg');

const shouldUseSsl = String(process.env.DB_SSL || 'true').toLowerCase() === 'true';

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  ssl: shouldUseSsl ? { rejectUnauthorized: false } : false,
});

module.exports = { pool };
