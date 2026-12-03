// "Today" is the UK date, so the API agrees with the app around midnight.
// Run with: npm test
const test = require('node:test');
const assert = require('node:assert/strict');
const { today } = require('../src/validate');

test('00:30 UK time during BST is already the new day (UTC is still the day before)', () => {
  // 15 July 2026 00:30 BST = 14 July 2026 23:30 UTC
  assert.equal(today(new Date('2026-07-14T23:30:00Z')), '2026-07-15');
});

test('23:59 UK time during BST is still the same day', () => {
  // 14 July 2026 23:59 BST = 14 July 2026 22:59 UTC
  assert.equal(today(new Date('2026-07-14T22:59:00Z')), '2026-07-14');
});

test('in winter (GMT) the UK date and the UTC date are the same', () => {
  assert.equal(today(new Date('2026-01-15T00:30:00Z')), '2026-01-15');
  assert.equal(today(new Date('2026-01-14T23:30:00Z')), '2026-01-14');
});

test('clock change days', () => {
  // BST starts 29 March 2026 at 01:00 UTC and ends 25 October 2026 at 01:00 UTC.
  assert.equal(today(new Date('2026-03-28T23:30:00Z')), '2026-03-28'); // still GMT
  assert.equal(today(new Date('2026-10-24T23:30:00Z')), '2026-10-25'); // still BST
});

test('result is a YYYY-MM-DD date', () => {
  assert.match(today(), /^\d{4}-\d{2}-\d{2}$/);
});
