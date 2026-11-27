const router = require('express').Router();
const db = require('../db');
const { HttpError } = require('../errors');
const { availabilityExpr, toRoom, ROOM_SELECT } = require('../sql');
const { priceStay, parseStay } = require('../pricing');
const v = require('../validate');

const SORTS = {
  recommended: 'rating DESC, reviews DESC',
  price_asc: 'price ASC',
  price_desc: 'price DESC',
  rating: 'rating DESC',
};

// GET /api/rooms?type=&city=&q=&minPrice=&maxPrice=&guests=&checkIn=&checkOut=&sort=
// With checkIn+checkOut, sold-out rooms are left out and `available` shows free units.
router.get('/', async (req, res) => {
  const { type, city, q, minPrice, maxPrice, guests, checkIn, checkOut, sort = 'recommended' } = req.query;
  const params = [];
  const p = (val) => (params.push(val), `$${params.length}`);
  const where = ['r.active'];
  let avail = 'r.units';

  if (checkIn || checkOut) {
    const ci = v.parseDate(checkIn, 'checkIn');
    const co = v.parseDate(checkOut, 'checkOut');
    if (v.nightsBetween(ci, co) < 1) throw new HttpError(400, 'checkOut must be after checkIn');
    avail = availabilityExpr(p(ci), p(co));
  }
  if (type && type !== 'All') where.push(`r.type = ${p(type)}`);
  if (city) where.push(`h.city ILIKE ${p(city)}`);
  if (q) where.push(`(r.title || ' ' || h.name || ' ' || h.city || ' ' || r.type) ILIKE ${p(`%${String(q).slice(0, 80)}%`)}`);
  if (minPrice !== undefined) where.push(`r.price >= ${p(v.num(minPrice, 'minPrice'))}`);
  if (maxPrice !== undefined) where.push(`r.price <= ${p(v.num(maxPrice, 'maxPrice'))}`);
  if (guests !== undefined) where.push(`r.max_guests >= ${p(v.int(guests, 'guests', { min: 1 }))}`);
  const order = SORTS[sort];
  if (!order) throw new HttpError(400, `sort must be one of ${Object.keys(SORTS).join(', ')}`);

  const { rows } = await db.query(
    `SELECT * FROM (
       SELECT r.*, h.name AS hotel_name, h.city, ${avail} AS available
       FROM rooms r JOIN hotels h ON h.id = r.hotel_id
       WHERE ${where.join(' AND ')}
     ) x WHERE available > 0 ORDER BY ${order}, id`,
    params,
  );
  res.json({ rooms: rows.map(toRoom) });
});

router.get('/:id', async (req, res) => {
  const { rows } = await db.query(`${ROOM_SELECT} WHERE r.id = $1 AND r.active`, [req.params.id]);
  if (!rows[0]) throw new HttpError(404, 'Room not found');
  res.json({ room: toRoom(rows[0]) });
});

// GET /api/rooms/:id/availability?checkIn=&checkOut=
router.get('/:id/availability', async (req, res) => {
  const ci = v.parseDate(req.query.checkIn, 'checkIn');
  const co = v.parseDate(req.query.checkOut, 'checkOut');
  if (v.nightsBetween(ci, co) < 1) throw new HttpError(400, 'checkOut must be after checkIn');
  const { rows } = await db.query(
    `SELECT r.units, ${availabilityExpr('$2', '$3')} AS available FROM rooms r WHERE r.id = $1 AND r.active`,
    [req.params.id, ci, co],
  );
  if (!rows[0]) throw new HttpError(404, 'Room not found');
  res.json({ roomId: req.params.id, checkIn: ci, checkOut: co, ...rows[0] });
});

// GET /api/rooms/:id/quote?checkIn=&checkOut=&rooms=
// The price breakdown the app shows before booking, from the same code that prices bookings.
router.get('/:id/quote', async (req, res) => {
  const stay = parseStay(req.query);
  const { rows } = await db.query('SELECT price FROM rooms WHERE id = $1 AND active', [req.params.id]);
  if (!rows[0]) throw new HttpError(404, 'Room not found');
  res.json({
    quote: { roomId: req.params.id, checkIn: stay.checkIn, checkOut: stay.checkOut, ...priceStay(Number(rows[0].price), stay.nights, stay.rooms) },
  });
});

module.exports = router;
