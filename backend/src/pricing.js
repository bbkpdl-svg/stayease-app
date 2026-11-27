const { HttpError } = require('./errors');
const { taxRate, serviceFee, maxNights } = require('./config');
const v = require('./validate');

// The one place prices are calculated. Bookings and quotes both use it, so the
// price shown before booking is the price that gets charged.
function priceStay(nightlyPrice, nights, rooms) {
  const subtotal = v.round2(nightlyPrice * nights * rooms);
  const taxes = v.round2(subtotal * taxRate);
  const total = v.round2(subtotal + taxes + serviceFee);
  return { nightlyPrice, nights, rooms, subtotal, taxRate, taxes, serviceFee, total };
}

// Validates the dates and room count of a stay (shared by quotes and bookings).
function parseStay({ checkIn, checkOut, rooms }) {
  const ci = v.parseDate(checkIn, 'checkIn');
  const co = v.parseDate(checkOut, 'checkOut');
  const nights = v.nightsBetween(ci, co);
  if (ci < v.today()) throw new HttpError(400, 'checkIn cannot be in the past');
  if (nights < 1) throw new HttpError(400, 'checkOut must be after checkIn');
  if (nights > maxNights) throw new HttpError(400, `Stays are limited to ${maxNights} nights`);
  const roomsCount = v.int(rooms, 'rooms', { min: 1, max: 4, def: 1 });
  return { checkIn: ci, checkOut: co, nights, rooms: roomsCount };
}

module.exports = { priceStay, parseStay };
