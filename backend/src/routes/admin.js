const router = require('express').Router();
const crypto = require('crypto');
const db = require('../db');
const { requireAuth, requireRole } = require('../auth');
const { HttpError } = require('../errors');
const { toRoom, ROOM_SELECT, BOOKING_SELECT, toBooking } = require('../sql');
const v = require('../validate');

router.use(requireAuth, requireRole('admin'));

const TYPES = ['Single Room', 'Double Room', 'Family Room', 'Suite'];

router.get('/stats', async (_req, res) => {
  const { rows: [s] } = await db.query(`
    SELECT
      (SELECT COUNT(*) FROM users WHERE role = 'customer')::int AS customers,
      (SELECT COUNT(*) FROM rooms WHERE active)::int AS active_rooms,
      COUNT(*) FILTER (WHERE status = 'confirmed')::int AS confirmed_bookings,
      COUNT(*) FILTER (WHERE status = 'cancelled')::int AS cancelled_bookings,
      COALESCE(SUM(total) FILTER (WHERE status = 'confirmed'), 0) AS revenue
    FROM bookings`);
  res.json({ stats: s });
});

router.get('/bookings', async (req, res) => {
  const params = [];
  const where = [];
  if (req.query.status) { params.push(req.query.status); where.push(`b.status = $${params.length}`); }
  if (req.query.roomId) { params.push(req.query.roomId); where.push(`b.room_id = $${params.length}`); }
  const { rows } = await db.query(
    `${BOOKING_SELECT} ${where.length ? `WHERE ${where.join(' AND ')}` : ''} ORDER BY b.created_at DESC LIMIT 200`,
    params,
  );
  res.json({ bookings: rows.map(toBooking) });
});

function roomFields(b, partial) {
  const out = {};
  const set = (key, fn) => { if (!partial || b[key] !== undefined) out[key] = fn(); };
  set('hotelId', () => v.str(b.hotelId, 'hotelId'));
  set('title', () => v.str(b.title, 'title', { max: 100 }));
  set('type', () => {
    if (!TYPES.includes(b.type)) throw new HttpError(400, `type must be one of ${TYPES.join(', ')}`);
    return b.type;
  });
  set('price', () => v.num(b.price, 'price', { min: 1 }));
  set('maxGuests', () => v.int(b.maxGuests, 'maxGuests', { min: 1, max: 12 }));
  set('units', () => v.int(b.units, 'units', { min: 1, max: 200, def: 1 }));
  set('description', () => v.str(b.description, 'description', { min: 0, max: 2000, optional: true }) ?? '');
  set('amenities', () => (Array.isArray(b.amenities) ? b.amenities.map((a) => v.str(a, 'amenity', { max: 40 })) : []));
  set('images', () => (Array.isArray(b.images) ? b.images.map((a) => v.str(a, 'image', { max: 500 })) : []));
  set('active', () => Boolean(b.active));
  return out;
}

const COLUMNS = { hotelId: 'hotel_id', maxGuests: 'max_guests' };

router.post('/rooms', async (req, res) => {
  const f = roomFields(req.body || {}, false);
  const id = req.body.id ? v.str(req.body.id, 'id', { max: 60 }) : `r-${crypto.randomBytes(4).toString('hex')}`;
  try {
    await db.query(
      `INSERT INTO rooms (id, hotel_id, title, type, price, max_guests, units, description, amenities, images)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10)`,
      [id, f.hotelId, f.title, f.type, f.price, f.maxGuests, f.units, f.description, f.amenities, f.images],
    );
  } catch (e) {
    if (e.code === '23505') throw new HttpError(409, 'A room with this id already exists');
    if (e.code === '23503') throw new HttpError(400, 'Unknown hotelId');
    throw e;
  }
  const { rows } = await db.query(`${ROOM_SELECT} WHERE r.id = $1`, [id]);
  res.status(201).json({ room: toRoom(rows[0]) });
});

router.put('/rooms/:id', async (req, res) => {
  const f = roomFields(req.body || {}, true);
  const keys = Object.keys(f);
  if (!keys.length) throw new HttpError(400, 'Nothing to update');
  const sets = keys.map((k, i) => `${COLUMNS[k] || k} = $${i + 1}`);
  let rowCount;
  try {
    ({ rowCount } = await db.query(
      `UPDATE rooms SET ${sets.join(', ')} WHERE id = $${keys.length + 1}`,
      [...keys.map((k) => f[k]), req.params.id],
    ));
  } catch (e) {
    if (e.code === '23503') throw new HttpError(400, 'Unknown hotelId');
    throw e;
  }
  if (!rowCount) throw new HttpError(404, 'Room not found');
  const { rows } = await db.query(`${ROOM_SELECT} WHERE r.id = $1`, [req.params.id]);
  res.json({ room: toRoom(rows[0]) });
});

// Soft delete: keeps booking history intact.
router.delete('/rooms/:id', async (req, res) => {
  const { rowCount } = await db.query('UPDATE rooms SET active = FALSE WHERE id = $1', [req.params.id]);
  if (!rowCount) throw new HttpError(404, 'Room not found');
  res.status(204).end();
});

module.exports = router;
