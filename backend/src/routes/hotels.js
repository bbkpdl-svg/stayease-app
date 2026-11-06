const router = require('express').Router();
const db = require('../db');
const { HttpError } = require('../errors');
const { toRoom, ROOM_SELECT } = require('../sql');

router.get('/', async (_req, res) => {
  const { rows } = await db.query('SELECT * FROM hotels ORDER BY rating DESC, name');
  res.json({ hotels: rows });
});

router.get('/:id', async (req, res) => {
  const { rows } = await db.query('SELECT * FROM hotels WHERE id = $1', [req.params.id]);
  if (!rows[0]) throw new HttpError(404, 'Hotel not found');
  const rooms = await db.query(`${ROOM_SELECT} WHERE r.hotel_id = $1 AND r.active ORDER BY r.price`, [req.params.id]);
  res.json({ hotel: rows[0], rooms: rooms.rows.map(toRoom) });
});

module.exports = router;
