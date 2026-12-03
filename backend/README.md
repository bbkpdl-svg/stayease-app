# StayEase backend (Express + PostgreSQL)

REST API for the StayEase app: JWT auth (bcrypt), customer/admin roles, room search with date availability,
bookings with server-side pricing, cancellation, favorites, and admin room/booking management.

## Setup (Windows / PowerShell)

1. Install Node 18+ and PostgreSQL, then create a database: `createdb -U postgres stayease`
2. In this folder:
```powershell
copy .env.example .env      # then edit DATABASE_URL and set JWT_SECRET
npm install
npm run db:init             # creates tables (safe to re-run)
npm run db:seed             # hotels, rooms, admin user (safe to re-run)
npm start                   # http://localhost:3000
npm run smoke               # in a second terminal: end-to-end checks
npm test                    # unit tests (no database needed)
```
If a stray `node_modules` folder came with the download, delete it before `npm install`.

## Endpoints (all under /api, JSON)

| Method | Path | Auth | Notes |
|---|---|---|---|
| POST | /auth/register, /auth/login | - | returns `{ token, user }` |
| GET/PATCH | /auth/me | user | |
| GET | /hotels, /hotels/:id | - | |
| GET | /rooms | - | `type, city, q, minPrice, maxPrice, guests, checkIn, checkOut, sort` (recommended, price_asc, price_desc, rating). With dates, sold-out rooms are hidden |
| GET | /rooms/:id, /rooms/:id/availability?checkIn=&checkOut= | - | |
| GET | /rooms/:id/quote?checkIn=&checkOut=&rooms= | - | price breakdown before booking: `{ quote: { nights, rooms, nightlyPrice, subtotal, taxRate, taxes, serviceFee, total, ... } }` |
| POST | /bookings | user | `{ roomId, checkIn, checkOut, adults, children, rooms, guest:{name,email,phone}, notes, paymentMethod }` |
| GET | /bookings, /bookings/:ref | user | own bookings only |
| POST | /bookings/:ref/cancel | user | before check-in (admins any time) |
| GET/PUT/DELETE | /favorites, /favorites/:roomId | user | |
| GET | /admin/stats, /admin/bookings | admin | |
| POST/PUT/DELETE | /admin/rooms, /admin/rooms/:id | admin | delete is a soft delete |

Send `Authorization: Bearer <token>`. Dates are `YYYY-MM-DD`. Errors look like `{ "error": "message" }`.

## Design notes
- **No double booking:** each room type has `units`. A booking locks the room row (`SELECT ... FOR UPDATE`) inside a transaction,
  then checks the peak nightly occupancy for the requested dates. Back-to-back stays are fine; parallel requests for the last unit
  produce exactly one success (covered by the smoke test).
- **Pricing is server-side:** nights x price x rooms, +10% tax, +12 service fee, all in `src/pricing.js` (rates in `src/config.js`).
  The app shows the breakdown from `/rooms/:id/quote` and never calculates prices itself. Client totals are ignored.
- **"Today" is the UK date** (Europe/London, so BST in summer) in both the API (`today()` in `src/validate.js`) and the app
  (`lib/dates.dart`), whatever timezone the server or phone uses. It decides whether a check-in is in the past and whether a
  booking can still be cancelled. Tests: `test/today.test.js` here and `test/uk_date_test.dart` in the app.
- Payment is not integrated: `paymentMethod` is only recorded. Add Stripe or similar before real use.
- Change the seeded admin password (`ADMIN_PASSWORD`) and use a long random `JWT_SECRET`. Set `CORS_ORIGIN` to your real origin in production.
