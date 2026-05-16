const express = require('express');

const { pool } = require('../db');

const router = express.Router();

function parseDateParam(rawDate) {
  if (!rawDate || !/^\d{4}-\d{2}-\d{2}$/.test(rawDate)) {
    return null;
  }
  return rawDate;
}

router.get('/food-items', async (req, res) => {
  const day = parseDateParam(req.query.date);
  if (!day) {
    return res.status(400).json({ message: 'Query param date=YYYY-MM-DD is required.' });
  }

  try {
    const result = await pool.query(
      `
      SELECT
        id,
        barcode,
        name,
        calories,
        protein,
        carbs,
        fat,
        quantity,
        image_url AS "imageUrl",
        timestamp,
        brand,
        serving_size AS "servingSize"
      FROM food_items
      WHERE user_id = $1 AND DATE(timestamp) = $2::date
      ORDER BY timestamp DESC
      `,
      [req.user.userId, day]
    );

    return res.json({ items: result.rows });
  } catch (error) {
    return res.status(500).json({ message: 'Unable to fetch food items.', details: error.message });
  }
});

router.post('/food-items', async (req, res) => {
  const item = req.body;

  if (!item || !item.id || !item.name) {
    return res.status(400).json({ message: 'Food item payload is invalid.' });
  }

  try {
    await pool.query(
      `
      INSERT INTO food_items (
        user_id,
        id,
        barcode,
        name,
        calories,
        protein,
        carbs,
        fat,
        quantity,
        image_url,
        timestamp,
        brand,
        serving_size
      ) VALUES (
        $1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13
      )
      ON CONFLICT (user_id, id)
      DO UPDATE SET
        barcode = EXCLUDED.barcode,
        name = EXCLUDED.name,
        calories = EXCLUDED.calories,
        protein = EXCLUDED.protein,
        carbs = EXCLUDED.carbs,
        fat = EXCLUDED.fat,
        quantity = EXCLUDED.quantity,
        image_url = EXCLUDED.image_url,
        timestamp = EXCLUDED.timestamp,
        brand = EXCLUDED.brand,
        serving_size = EXCLUDED.serving_size
      `,
      [
        req.user.userId,
        String(item.id),
        String(item.barcode || ''),
        String(item.name || ''),
        Number(item.calories || 0),
        Number(item.protein || 0),
        Number(item.carbs || 0),
        Number(item.fat || 0),
        Number(item.quantity || 1),
        String(item.imageUrl || ''),
        item.timestamp,
        item.brand ? String(item.brand) : null,
        item.servingSize ? String(item.servingSize) : null,
      ]
    );

    return res.status(201).json({ ok: true });
  } catch (error) {
    return res.status(500).json({ message: 'Unable to save food item.', details: error.message });
  }
});

router.delete('/food-items/:id', async (req, res) => {
  try {
    await pool.query(
      'DELETE FROM food_items WHERE user_id = $1 AND id = $2',
      [req.user.userId, req.params.id]
    );
    return res.json({ ok: true });
  } catch (error) {
    return res.status(500).json({ message: 'Unable to delete food item.', details: error.message });
  }
});

router.get('/goals', async (req, res) => {
  try {
    const result = await pool.query(
      `
      SELECT calories, protein, carbs, fat, water_ml AS "waterMl"
      FROM goals
      WHERE user_id = $1
      `,
      [req.user.userId]
    );

    if (result.rowCount === 0) {
      return res.json({ goals: null });
    }

    return res.json({ goals: result.rows[0] });
  } catch (error) {
    return res.status(500).json({ message: 'Unable to fetch goals.', details: error.message });
  }
});

router.put('/goals', async (req, res) => {
  const goals = req.body;

  try {
    await pool.query(
      `
      INSERT INTO goals (user_id, calories, protein, carbs, fat, water_ml)
      VALUES ($1, $2, $3, $4, $5, $6)
      ON CONFLICT (user_id)
      DO UPDATE SET
        calories = EXCLUDED.calories,
        protein = EXCLUDED.protein,
        carbs = EXCLUDED.carbs,
        fat = EXCLUDED.fat,
        water_ml = EXCLUDED.water_ml,
        updated_at = NOW()
      `,
      [
        req.user.userId,
        Number(goals.calories || 0),
        Number(goals.protein || 0),
        Number(goals.carbs || 0),
        Number(goals.fat || 0),
        Number(goals.waterMl || 0),
      ]
    );

    return res.json({ ok: true });
  } catch (error) {
    return res.status(500).json({ message: 'Unable to save goals.', details: error.message });
  }
});

router.get('/water', async (req, res) => {
  const day = parseDateParam(req.query.date);
  if (!day) {
    return res.status(400).json({ message: 'Query param date=YYYY-MM-DD is required.' });
  }

  try {
    const result = await pool.query(
      'SELECT value_ml AS "valueMl" FROM water_logs WHERE user_id = $1 AND day = $2::date',
      [req.user.userId, day]
    );

    return res.json({ valueMl: result.rowCount === 0 ? 0 : result.rows[0].valueMl });
  } catch (error) {
    return res.status(500).json({ message: 'Unable to fetch water intake.', details: error.message });
  }
});

router.put('/water', async (req, res) => {
  const day = parseDateParam(req.body.date);
  const valueMl = Number(req.body.valueMl || 0);

  if (!day) {
    return res.status(400).json({ message: 'Body field date=YYYY-MM-DD is required.' });
  }

  try {
    await pool.query(
      `
      INSERT INTO water_logs (user_id, day, value_ml)
      VALUES ($1, $2::date, $3)
      ON CONFLICT (user_id, day)
      DO UPDATE SET value_ml = EXCLUDED.value_ml, updated_at = NOW()
      `,
      [req.user.userId, day, valueMl]
    );

    return res.json({ ok: true });
  } catch (error) {
    return res.status(500).json({ message: 'Unable to save water intake.', details: error.message });
  }
});

module.exports = { dataRouter: router };
