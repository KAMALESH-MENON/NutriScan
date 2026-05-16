const dotenv = require('dotenv');
const express = require('express');
const cors = require('cors');

dotenv.config();

const { pool } = require('./db');
const { authMiddleware } = require('./middleware/auth');
const { authRouter } = require('./routes/auth');
const { dataRouter } = require('./routes/data');

const app = express();
const port = Number(process.env.PORT || 4000);

app.use(cors({ origin: process.env.CORS_ORIGIN || '*' }));
app.use(express.json({ limit: '1mb' }));

app.get('/health', async (_, res) => {
  try {
    await pool.query('SELECT 1');
    return res.json({ ok: true, database: 'connected' });
  } catch (error) {
    return res.status(500).json({ ok: false, error: error.message });
  }
});

app.use('/auth', authRouter);
app.use('/api', authMiddleware, dataRouter);

app.use((error, _, res, __) => {
  return res.status(500).json({ message: 'Unexpected server error.', details: error.message });
});

app.listen(port, () => {
  console.log(`NutriScan backend running on port ${port}`);
});
