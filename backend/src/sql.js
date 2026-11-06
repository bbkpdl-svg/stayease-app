// Free units of room `r` for the nights [checkIn, checkOut).
// Uses PEAK nightly occupancy, so back-to-back bookings never block each other.
// `a` and `b` are SQL placeholders such as '$2' and '$3'. The outer query must alias rooms as r.
const availabilityExpr = (a, b) => `
  (r.units - COALESCE((
    SELECT MAX(occ) FROM (
      SELECT COALESCE(SUM(bk.rooms_count), 0) AS occ
      FROM generate_series(${a}::date, ${b}::date - 1, interval '1 day') AS d
      LEFT JOIN bookings bk
        ON bk.room_id = r.id AND bk.status = 'confirmed'
       AND bk.check_in <= d::date AND bk.check_out > d::date
      GROUP BY d
    ) t
  ), 0))::int`;

const toRoom = (row) => ({
  id: row.id,
  hotel: { id: row.hotel_id, name: row.hotel_name, city: row.city },
  title: row.title,
  type: row.type,
  price: row.price,
  rating: row.rating,
  reviews: row.reviews,
  maxGuests: row.max_guests,
  units: row.units,
  amenities: row.amenities,
  description: row.description,
  images: row.images,
  active: row.active,
  ...(row.available !== undefined ? { available: row.available } : {}),
});

const ROOM_SELECT = `SELECT r.*, h.name AS hotel_name, h.city FROM rooms r JOIN hotels h ON h.id = r.hotel_id`;

const BOOKING_SELECT = `
  SELECT b.*, (b.check_out - b.check_in) AS nights,
         r.title AS room_title, r.type AS room_type, r.images[1] AS room_image,
         h.name AS hotel_name, h.city
  FROM bookings b JOIN rooms r ON r.id = b.room_id JOIN hotels h ON h.id = r.hotel_id`;

const toBooking = (b) => ({
  ref: b.ref,
  status: b.status,
  room: { id: b.room_id, title: b.room_title, type: b.room_type, image: b.room_image },
  hotel: { name: b.hotel_name, city: b.city },
  checkIn: b.check_in,
  checkOut: b.check_out,
  nights: b.nights,
  adults: b.adults,
  children: b.children,
  rooms: b.rooms_count,
  pricing: { subtotal: b.subtotal, taxes: b.taxes, serviceFee: b.service_fee, total: b.total },
  guest: { name: b.guest_name, email: b.guest_email, phone: b.guest_phone },
  notes: b.notes,
  paymentMethod: b.payment_method,
  createdAt: b.created_at,
  cancelledAt: b.cancelled_at,
});

module.exports = { availabilityExpr, toRoom, ROOM_SELECT, BOOKING_SELECT, toBooking };
