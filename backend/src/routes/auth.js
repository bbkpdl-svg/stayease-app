const router = require('express').Router();
const bcrypt = require('bcryptjs');
const db = require('../db');
const { sign, requireAuth } = require('../auth');
const { HttpError } = require('../errors');
const v = require('../validate');

const publicUser = (u) => ({ id: u.id, name: u.name, email: u.email, phone: u.phone, role: u.role });

router.post('/register', async (req, res) => {
  const name = v.str(req.body.name, 'name', { min: 2, max: 100 });
  const email = v.email(req.body.email);
  const phone = v.str(req.body.phone, 'phone', { optional: true, max: 30 });
  const password = v.str(req.body.password, 'password', { min: 8, max: 72 });
  const hash = await bcrypt.hash(password, 10);
  try {
    const { rows } = await db.query(
      `INSERT INTO users (name, email, phone, password_hash) VALUES ($1,$2,$3,$4) RETURNING *`,
      [name, email, phone, hash],
    );
    res.status(201).json({ token: sign(rows[0]), user: publicUser(rows[0]) });
  } catch (e) {
    if (e.code === '23505') throw new HttpError(409, 'An account with this email already exists');
    throw e;
  }
});

router.post('/login', async (req, res) => {
  const email = v.email(req.body.email);
  const password = v.str(req.body.password, 'password', { max: 72 });
  const { rows } = await db.query('SELECT * FROM users WHERE email = $1', [email]);
  const ok = rows[0] && (await bcrypt.compare(password, rows[0].password_hash));
  if (!ok) throw new HttpError(401, 'Incorrect email or password');
  res.json({ token: sign(rows[0]), user: publicUser(rows[0]) });
});

router.get('/me', requireAuth, async (req, res) => {
  const { rows } = await db.query('SELECT * FROM users WHERE id = $1', [req.user.id]);
  if (!rows[0]) throw new HttpError(401, 'Account no longer exists');
  res.json({ user: publicUser(rows[0]) });
});

router.patch('/me', requireAuth, async (req, res) => {
  const name = v.str(req.body.name, 'name', { min: 2, max: 100 });
  const phone = v.str(req.body.phone, 'phone', { optional: true, max: 30 });
  const { rows } = await db.query('UPDATE users SET name=$1, phone=$2 WHERE id=$3 RETURNING *', [name, phone, req.user.id]);
  res.json({ user: publicUser(rows[0]) });
});

module.exports = router;
