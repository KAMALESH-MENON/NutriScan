const fs = require('fs');
const path = require('path');
const { Pool } = require('pg');
require('dotenv').config({ path: path.join(__dirname, 'backend/.env') });

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  ssl: { rejectUnauthorized: false }
});

const schema = fs.readFileSync(path.join(__dirname, 'backend/src/schema.sql'), 'utf8');

pool.query(schema)
  .then(() => {
    console.log('Schema executed successfully');
    process.exit(0);
  })
  .catch(err => {
    console.error('Error executing schema:', err);
    process.exit(1);
  });
