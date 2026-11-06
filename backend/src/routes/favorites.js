const router = require('express').Router();
const db = require('../db');
const { requireAuth } = require('../auth');
const { HttpError } = require('../errors');
const { toRoom, ROOM_SELECT } = require('../sql');

router.use(requireAuth);

router.get('/', async (req, res) => {
  const { rows } = await db.query(
    `${ROOM_SELECT} JOIN favorites f ON f.room_id = r.id WHERE f.user_id = $1 AND r.active ORDER BY r.title`,
    [req.user.id],
  );
  res.json({ rooms: rows.map(toRoom) });
});

router.put('/:roomId', async (req, res) => {
  try {
    await db.query('INSERT INTO favorites (user_id, room_id) VALUES ($1,$2) ON CONFLICT DO NOTHING', [req.user.id, req.params.roomId]);
  } catch (e) {
    if (e.code === '23503') throw new HttpError(404, 'Room not found');
    throw e;
  }
  res.status(204).end();
});

router.delete('/:roomId', async (req, res) => {
  await db.query('DELETE FROM favorites WHERE user_id = $1 AND room_id = $2', [req.user.id, req.params.roomId]);
  res.status(204).end();
});

module.exports = router;
