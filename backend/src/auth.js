const jwt = require('jsonwebtoken');
const { jwtSecret, jwtExpires } = require('./config');
const { HttpError } = require('./errors');

if (!jwtSecret || jwtSecret.length < 16) {
  console.error('JWT_SECRET is missing or too short (min 16 chars). Copy .env.example to .env and set it.');
  process.exit(1);
}

const sign = (user) => jwt.sign({ sub: user.id, role: user.role }, jwtSecret, { expiresIn: jwtExpires });

function requireAuth(req, _res, next) {
  const [scheme, token] = (req.headers.authorization || '').split(' ');
  if (scheme !== 'Bearer' || !token) throw new HttpError(401, 'Missing bearer token');
  try {
    const p = jwt.verify(token, jwtSecret);
    req.user = { id: p.sub, role: p.role };
  } catch {
    throw new HttpError(401, 'Invalid or expired token');
  }
  next();
}

const requireRole = (role) => (req, _res, next) => {
  if (req.user?.role !== role) throw new HttpError(403, 'Forbidden');
  next();
};

module.exports = { sign, requireAuth, requireRole };
