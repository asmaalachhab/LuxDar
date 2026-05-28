'use strict';

const crypto = require('crypto');
const bcrypt = require('bcryptjs');
const env = require('../config/env');
const { query } = require('../config/database');

const generate = () => String(Math.floor(100000 + Math.random() * 900000));

const create = async ({ userId, channel, purpose }) => {
  const code = generate();
  const hash = await bcrypt.hash(code, 8);
  const expires = new Date(Date.now() + env.otp.expiresMinutes * 60 * 1000);
  await query(
    `INSERT INTO otp_codes(user_id, channel, code_hash, purpose, expires_at)
     VALUES ($1,$2,$3,$4,$5)`,
    [userId, channel, hash, purpose, expires],
  );
  // En dev, on retourne le code pour le voir dans la réponse. En prod : envoyer par email/SMS.
  return { code, expiresAt: expires };
};

const verify = async ({ userId, purpose, code }) => {
  const r = await query(
    `SELECT id, code_hash, expires_at, consumed_at FROM otp_codes
     WHERE user_id=$1 AND purpose=$2 AND consumed_at IS NULL
     ORDER BY created_at DESC LIMIT 1`,
    [userId, purpose],
  );
  if (!r.rows.length) return false;
  const row = r.rows[0];
  if (row.expires_at < new Date()) return false;
  const ok = await bcrypt.compare(code, row.code_hash);
  if (!ok) return false;
  await query(`UPDATE otp_codes SET consumed_at = now() WHERE id=$1`, [row.id]);
  return true;
};

module.exports = { create, verify };
