const { HttpError } = require('./errors');

const DATE_RE = /^\d{4}-\d{2}-\d{2}$/;
const EMAIL_RE = /^[^@\s]+@[^@\s]+\.[^@\s]+$/;

const today = () => new Date().toISOString().slice(0, 10);

function parseDate(v, field) {
  if (typeof v !== 'string' || !DATE_RE.test(v)) throw new HttpError(400, `${field} must be a date like 2026-12-24`);
  const d = new Date(`${v}T00:00:00Z`);
  if (Number.isNaN(d.getTime()) || d.toISOString().slice(0, 10) !== v) throw new HttpError(400, `${field} is not a valid date`);
  return v;
}

const nightsBetween = (a, b) => Math.round((Date.parse(`${b}T00:00:00Z`) - Date.parse(`${a}T00:00:00Z`)) / 86400000);

function int(v, field, { min, max, def } = {}) {
  if (v === undefined || v === null || v === '') {
    if (def !== undefined) return def;
    throw new HttpError(400, `${field} is required`);
  }
  const n = Number(v);
  if (!Number.isInteger(n) || (min !== undefined && n < min) || (max !== undefined && n > max)) {
    throw new HttpError(400, `${field} must be a whole number${min !== undefined ? ` >= ${min}` : ''}${max !== undefined ? ` <= ${max}` : ''}`);
  }
  return n;
}

function num(v, field, { min = 0 } = {}) {
  const n = Number(v);
  if (v === undefined || v === null || v === '' || !Number.isFinite(n) || n < min) throw new HttpError(400, `${field} must be a number >= ${min}`);
  return n;
}

function str(v, field, { min = 1, max = 200, optional = false } = {}) {
  if (v === undefined || v === null || v === '') {
    if (optional) return null;
    throw new HttpError(400, `${field} is required`);
  }
  if (typeof v !== 'string') throw new HttpError(400, `${field} must be text`);
  const s = v.trim();
  if (s.length < min || s.length > max) throw new HttpError(400, `${field} must be ${min}-${max} characters`);
  return s;
}

function email(v, field = 'email') {
  const s = str(v, field, { max: 254 }).toLowerCase();
  if (!EMAIL_RE.test(s)) throw new HttpError(400, `${field} is not a valid email`);
  return s;
}

const round2 = (n) => Math.round(n * 100) / 100;

module.exports = { today, parseDate, nightsBetween, int, num, str, email, round2 };
