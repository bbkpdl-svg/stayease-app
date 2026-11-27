const jwt = require('jsonwebtoken');
const { jwtSecret, jwtExpires } = require('./config');
const { HttpError } = require('./errors');
const db = require('./db');

if (!jwtSecret || jwtSecret.length < 16) {
  console.error('JWT_SECRET is missing or too short (min 16 chars). Copy .env.example to .env and set it.');
  process.exit(1);
}

const sign = (user) => jwt.sign({ sub: user.id, role: user.role }, jwtSecret, { expiresIn: jwtExpires });

// A token stays cryptographically valid after its account is deleted, so the user is looked up
// on every request. Without this, a deleted account's token reached the route handlers and
// crashed them (e.g. PATCH /me on a missing row, or a foreign-key error on insert) with a 500.
async function requireAuth(req, _res, next) {
  const [scheme, token] = (req.headers.authorization || '').split(' ');
  if (scheme !== 'Bearer' || !token) throw new HttpError(401, 'Missing bearer token');
  let p;
  try {
    p = jwt.verify(token, jwtSecret);
  } catch {
    throw new HttpError(401, 'Invalid or expired token');
  }
  const { rows } = await db.query('SELECT id, role FROM users WHERE id = $1', [p.sub]);
  if (!rows[0]) throw new HttpError(401, 'Account no longer exists');
  req.user = { id: rows[0].id, role: rows[0].role };
  next();
}

const requireRole = (role) => (req, _res, next) => {
  if (req.user?.role !== role) throw new HttpError(403, 'Forbidden');
  next();
};

module.exports = { sign, requireAuth, requireRole };
