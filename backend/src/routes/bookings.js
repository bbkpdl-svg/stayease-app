const router = require('express').Router();
const crypto = require('crypto');
const db = require('../db');
const { requireAuth } = require('../auth');
const { HttpError } = require('../errors');
const { availabilityExpr, BOOKING_SELECT, toBooking } = require('../sql');
const { taxRate, serviceFee, maxNights } = require('../config');
const v = require('../validate');

router.use(requireAuth);

async function loadBooking(ref) {
  const { rows } = await db.query(`${BOOKING_SELECT} WHERE b.ref = $1`, [ref]);
  return rows[0];
}

// Create a booking. Prices are always computed on the server.
router.post('/', async (req, res) => {
  const b = req.body || {};
  const roomId = v.str(b.roomId, 'roomId');
  const checkIn = v.parseDate(b.checkIn, 'checkIn');
  const checkOut = v.parseDate(b.checkOut, 'checkOut');
  const nights = v.nightsBetween(checkIn, checkOut);
  if (checkIn < v.today()) throw new HttpError(400, 'checkIn cannot be in the past');
  if (nights < 1) throw new HttpError(400, 'checkOut must be after checkIn');
  if (nights > maxNights) throw new HttpError(400, `Stays are limited to ${maxNights} nights`);

  const adults = v.int(b.adults, 'adults', { min: 1, max: 16 });
  const children = v.int(b.children, 'children', { min: 0, max: 16, def: 0 });
  const roomsCount = v.int(b.rooms, 'rooms', { min: 1, max: 4, def: 1 });
  const guest = b.guest || {};
  const guestName = v.str(guest.name, 'guest.name', { min: 2, max: 100 });
  const guestEmail = v.email(guest.email, 'guest.email');
  const guestPhone = v.str(guest.phone, 'guest.phone', { min: 7, max: 30 });
  const notes = v.str(b.notes, 'notes', { optional: true, max: 500 });
  const paymentMethod = b.paymentMethod ?? 'card';
  if (!['card', 'hotel'].includes(paymentMethod)) throw new HttpError(400, "paymentMethod must be 'card' or 'hotel'");

  let bookingRef = null;
  // A 6-digit reference can (rarely) collide; a unique violation aborts the tx, so retry the whole tx.
  for (let attempt = 0; attempt < 3 && !bookingRef; attempt++) {
    try {
      bookingRef = await db.withTx(async (c) => {
        // Lock the room row: concurrent bookings for the same room queue up here,
        // so availability is checked and the booking inserted without a race.
        const { rows: [room] } = await c.query('SELECT * FROM rooms WHERE id = $1 AND active FOR UPDATE', [roomId]);
        if (!room) throw new HttpError(404, 'Room not found');
        if (adults + children > room.max_guests * roomsCount) {
          throw new HttpError(400, `This room sleeps ${room.max_guests} guest(s) per room (${room.max_guests * roomsCount} for ${roomsCount} room(s))`);
        }

        const { rows: [{ available }] } = await c.query(
          `SELECT ${availabilityExpr('$2', '$3')} AS available FROM rooms r WHERE r.id = $1`,
          [roomId, checkIn, checkOut],
        );
        if (available < roomsCount) {
          throw new HttpError(409, available > 0 ? `Only ${available} room(s) left for those dates` : 'Sold out for those dates');
        }

        const subtotal = v.round2(room.price * nights * roomsCount);
        const taxes = v.round2(subtotal * taxRate);
        const total = v.round2(subtotal + taxes + serviceFee);
        const ref = `SE-${crypto.randomInt(100000, 1000000)}`;
        await c.query(
          `INSERT INTO bookings (ref, user_id, room_id, check_in, check_out, adults, children, rooms_count,
             subtotal, taxes, service_fee, total, guest_name, guest_email, guest_phone, notes, payment_method)
           VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17)`,
          [ref, req.user.id, roomId, checkIn, checkOut, adults, children, roomsCount,
           subtotal, taxes, serviceFee, total, guestName, guestEmail, guestPhone, notes, paymentMethod],
        );
        return ref;
      });
    } catch (e) {
      if (e.code === '23505' && e.constraint === 'bookings_ref_key') continue;
      throw e;
    }
  }
  if (!bookingRef) throw new HttpError(503, 'Could not generate a booking reference, please try again');
  res.status(201).json({ booking: toBooking(await loadBooking(bookingRef)) });
});

router.get('/', async (req, res) => {
  const { rows } = await db.query(`${BOOKING_SELECT} WHERE b.user_id = $1 ORDER BY b.created_at DESC`, [req.user.id]);
  res.json({ bookings: rows.map(toBooking) });
});

router.get('/:ref', async (req, res) => {
  const row = await loadBooking(req.params.ref);
  // 404 (not 403) so references of other users are not revealed
  if (!row || (row.user_id !== req.user.id && req.user.role !== 'admin')) throw new HttpError(404, 'Booking not found');
  res.json({ booking: toBooking(row) });
});

router.post('/:ref/cancel', async (req, res) => {
  const row = await loadBooking(req.params.ref);
  if (!row || (row.user_id !== req.user.id && req.user.role !== 'admin')) throw new HttpError(404, 'Booking not found');
  if (row.status === 'cancelled') throw new HttpError(409, 'Booking is already cancelled');
  if (req.user.role !== 'admin' && row.check_in <= v.today()) throw new HttpError(409, 'Bookings can only be cancelled before the check-in date');
  // Only flip a still-confirmed booking, so two simultaneous cancels cannot both succeed.
  const { rowCount } = await db.query(
    `UPDATE bookings SET status = 'cancelled', cancelled_at = now() WHERE ref = $1 AND status = 'confirmed'`,
    [row.ref],
  );
  if (!rowCount) throw new HttpError(409, 'Booking is already cancelled');
  res.json({ booking: toBooking(await loadBooking(row.ref)) });
});

module.exports = router;
