'use strict';

const crypto = require('crypto');
const jwt = require('jsonwebtoken');
const env = require('../config/env');
const { query } = require('../config/database');

const signAccess = (user) => jwt.sign(
  { sub: user.id, email: user.email, role: user.role },
  env.jwt.secret,
  { expiresIn: env.jwt.expiresIn, issuer: 'luxdar' },
);

const hashToken = (raw) => crypto.createHash('sha256').update(raw).digest('hex');

const issueRefresh = async (userId, meta = {}) => {
  const raw = crypto.randomBytes(48).toString('hex');
  const tokenHash = hashToken(raw);
  const days = parseInt(env.jwt.refreshExpiresIn, 10) || 30;
  const expires = new Date(Date.now() + days * 24 * 3600 * 1000);
  await query(
    `INSERT INTO refresh_tokens(user_id, token_hash, user_agent, ip, expires_at)
     VALUES ($1,$2,$3,$4,$5)`,
    [userId, tokenHash, meta.userAgent || null, meta.ip || null, expires],
  );
  return raw;
};

const consumeRefresh = async (raw) => {
  const hash = hashToken(raw);
  const r = await query(
    `SELECT user_id, expires_at, revoked_at FROM refresh_tokens WHERE token_hash=$1`,
    [hash],
  );
  if (!r.rows.length) return null;
  const row = r.rows[0];
  if (row.revoked_at || row.expires_at < new Date()) return null;
  return row.user_id;
};

const rotateRefresh = async (raw, meta = {}) => {
  const userId = await consumeRefresh(raw);
  if (!userId) return null;
  await revokeRefresh(raw);
  const refreshToken = await issueRefresh(userId, meta);
  return { userId, refreshToken };
};

const revokeRefresh = async (raw) => {
  await query(`UPDATE refresh_tokens SET revoked_at = now() WHERE token_hash=$1`, [hashToken(raw)]);
};

const revokeAllForUser = async (userId) => {
  await query(`UPDATE refresh_tokens SET revoked_at = now() WHERE user_id=$1 AND revoked_at IS NULL`, [userId]);
};

module.exports = { signAccess, issueRefresh, consumeRefresh, rotateRefresh, revokeRefresh, revokeAllForUser, hashToken };
