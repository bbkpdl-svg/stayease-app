// End-to-end check against a running server:  npm start  (other terminal)  then  npm run smoke
const BASE = process.env.BASE_URL || 'http://localhost:3000/api';
const ADMIN = { email: process.env.ADMIN_EMAIL || 'admin@stayease.test', password: process.env.ADMIN_PASSWORD || 'ChangeMe123!' };

let failed = 0;
const check = (name, cond, extra = '') => {
  console.log(`${cond ? 'PASS' : 'FAIL'}  ${name}${cond ? '' : `  ${extra}`}`);
  if (!cond) failed++;
};

async function api(method, path, { token, body } = {}) {
  const res = await fetch(BASE + path, {
    method,
    headers: { 'Content-Type': 'application/json', ...(token ? { Authorization: `Bearer ${token}` } : {}) },
    body: body ? JSON.stringify(body) : undefined,
  });
  const text = await res.text();
  return { status: res.status, data: text ? JSON.parse(text) : null };
}

// Each run books inside its own random future window, so the script can be re-run against the
// same database without colliding with bookings left by earlier runs.
const RUN_OFFSET = 100 + Math.floor(Math.random() * 600);
const addDays = (n) => new Date(Date.now() + (n < 0 ? n : n + RUN_OFFSET) * 86400000).toISOString().slice(0, 10);
const guest = { name: 'Test Guest', email: 'guest@example.com', phone: '+12345678' };
const book = (token, roomId, ci, co, extra = {}) =>
  api('POST', '/bookings', { token, body: { roomId, checkIn: ci, checkOut: co, adults: 2, children: 0, rooms: 1, guest, ...extra } });

(async () => {
  check('health', (await api('GET', '/health')).data?.ok === true);

  const all = await api('GET', '/rooms');
  check('lists 10 rooms', all.data.rooms?.length === 10, JSON.stringify(all.data));
  check('filter by type + price', (await api('GET', '/rooms?type=Suite&maxPrice=350')).data.rooms.every((r) => r.type === 'Suite' && r.price <= 350));
  check('invalid sort rejected', (await api('GET', '/rooms?sort=nope')).status === 400);
  check('oversized body -> 413', (await api('POST', '/auth/login', { body: { email: 'a'.repeat(200000), password: 'x' } })).status === 413);

  const email = `u${Date.now()}@example.com`;
  const reg = await api('POST', '/auth/register', { body: { name: 'Sam Tester', email, password: 'password123', phone: '+12345678' } });
  check('register', reg.status === 201 && reg.data.token);
  check('duplicate email -> 409', (await api('POST', '/auth/register', { body: { name: 'Sam Tester', email, password: 'password123' } })).status === 409);
  check('wrong password -> 401', (await api('POST', '/auth/login', { body: { email, password: 'wrong-password' } })).status === 401);
  const token = (await api('POST', '/auth/login', { body: { email, password: 'password123' } })).data.token;
  check('/auth/me', (await api('GET', '/auth/me', { token })).data.user.email === email);
  check('bookings need auth', (await api('GET', '/bookings')).status === 401);

  // quote before booking: 190 x 2 nights = 380, tax 38, fee 12 -> 430 (2 rooms: 760, 76, 12 -> 848)
  const q1 = await api('GET', `/rooms/sof-twin/quote?checkIn=${addDays(10)}&checkOut=${addDays(12)}`);
  check('quote', q1.status === 200 && q1.data.quote.subtotal === 380 && q1.data.quote.taxes === 38
    && q1.data.quote.serviceFee === 12 && q1.data.quote.total === 430, JSON.stringify(q1.data));
  const q2 = await api('GET', `/rooms/sof-twin/quote?checkIn=${addDays(10)}&checkOut=${addDays(12)}&rooms=2`);
  check('quote for 2 rooms', q2.data.quote?.total === 848, JSON.stringify(q2.data));
  check('quote past dates rejected', (await api('GET', `/rooms/sof-twin/quote?checkIn=${addDays(-2)}&checkOut=${addDays(1)}`)).status === 400);
  check('quote unknown room -> 404', (await api('GET', `/rooms/nope/quote?checkIn=${addDays(10)}&checkOut=${addDays(12)}`)).status === 404);

  // booking + server-side pricing matches the quote
  const b1 = await book(token, 'sof-twin', addDays(10), addDays(12));
  check('create booking at the quoted total', b1.status === 201 && b1.data.booking.pricing.total === q1.data.quote.total, JSON.stringify(b1.data));
  check('past dates rejected', (await book(token, 'sof-twin', addDays(-2), addDays(1))).status === 400);
  check('over capacity rejected', (await book(token, 'rose-single', addDays(10), addDays(11), { adults: 2 })).status === 400);
  check('my bookings', (await api('GET', '/bookings', { token })).data.bookings.length === 1);

  // inventory: sof-suite has 1 unit
  const s1 = await book(token, 'sof-suite', addDays(20), addDays(23));
  const s2 = await book(token, 'sof-suite', addDays(22), addDays(24));
  check('overlapping booking on last unit -> 409', s1.status === 201 && s2.status === 409, `${s1.status}/${s2.status}`);
  const s3 = await book(token, 'sof-suite', addDays(23), addDays(25));
  check('back-to-back stay allowed', s3.status === 201, JSON.stringify(s3.data));
  const avail = await api('GET', `/rooms/sof-suite/availability?checkIn=${addDays(20)}&checkOut=${addDays(23)}`);
  check('availability = 0', avail.data.available === 0);
  check('search hides sold-out room', !(await api('GET', `/rooms?checkIn=${addDays(20)}&checkOut=${addDays(23)}`)).data.rooms.some((r) => r.id === 'sof-suite'));

  // concurrency: 6 parallel requests for the same last unit -> exactly 1 wins
  const results = await Promise.all(Array.from({ length: 6 }, () => book(token, 'sof-suite', addDays(40), addDays(42))));
  const wins = results.filter((r) => r.status === 201).length;
  check('6 parallel bookings, 1 unit -> exactly 1 succeeds', wins === 1, results.map((r) => r.status).join(','));

  // cancel + ownership
  const other = (await api('POST', '/auth/register', { body: { name: 'Other User', email: `o${Date.now()}@example.com`, password: 'password123' } })).data.token;
  check("cannot see someone else's booking", (await api('GET', `/bookings/${s1.data.booking.ref}`, { token: other })).status === 404);
  check("cannot cancel someone else's booking", (await api('POST', `/bookings/${s1.data.booking.ref}/cancel`, { token: other })).status === 404);
  check('cancel own booking', (await api('POST', `/bookings/${s1.data.booking.ref}/cancel`, { token })).data.booking.status === 'cancelled');
  check('cancel twice -> 409', (await api('POST', `/bookings/${s1.data.booking.ref}/cancel`, { token })).status === 409);
  check('freed unit can be rebooked', (await book(token, 'sof-suite', addDays(20), addDays(22))).status === 201);

  // favorites
  check('add favorite', (await api('PUT', '/favorites/rose-sup', { token })).status === 204);
  check('favorite unknown room -> 404', (await api('PUT', '/favorites/nope', { token })).status === 404);
  check('list favorites', (await api('GET', '/favorites', { token })).data.rooms[0]?.id === 'rose-sup');
  check('remove favorite', (await api('DELETE', '/favorites/rose-sup', { token })).status === 204);

  // account deletion (right to erasure)
  const gone = await api('POST', '/auth/register', { body: { name: 'Delete Me', email: `d${Date.now()}@example.com`, password: 'password123' } });
  const goneToken = gone.data.token;
  await book(goneToken, 'rose-sup', addDays(60), addDays(61));
  check('delete account needs the password', (await api('DELETE', '/auth/me', { token: goneToken, body: { password: 'wrong-password' } })).status === 401);
  check('delete own account', (await api('DELETE', '/auth/me', { token: goneToken, body: { password: 'password123' } })).status === 204);
  check('deleted account cannot log in', (await api('POST', '/auth/login', { body: { email: gone.data.user.email, password: 'password123' } })).status === 401);
  check('old token stops working', (await api('GET', '/auth/me', { token: goneToken })).status === 401);

  // admin
  check('customer blocked from admin', (await api('GET', '/admin/stats', { token })).status === 403);
  const admin = (await api('POST', '/auth/login', { body: ADMIN })).data?.token;
  check('admin login', Boolean(admin));
  check('admin stats', (await api('GET', '/admin/stats', { token: admin })).data.stats.confirmed_bookings >= 1);
  const created = await api('POST', '/admin/rooms', { token: admin, body: { hotelId: 'bale', title: 'Test Room', type: 'Double Room', price: 99, maxGuests: 2, units: 2, amenities: ['Wifi'] } });
  check('admin creates room', created.status === 201, JSON.stringify(created.data));
  const rid = created.data.room.id;
  check('admin updates price', (await api('PUT', `/admin/rooms/${rid}`, { token: admin, body: { price: 120 } })).data.room.price === 120);
  check('admin deletes room (soft)', (await api('DELETE', `/admin/rooms/${rid}`, { token: admin })).status === 204);
  check('deleted room hidden', (await api('GET', `/rooms/${rid}`)).status === 404);

  console.log(failed ? `\n${failed} check(s) failed` : '\nAll checks passed');
  process.exit(failed ? 1 : 0);
})().catch((e) => { console.error(e); process.exit(1); });
