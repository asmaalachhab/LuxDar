'use strict';

const bcrypt = require('bcryptjs');
const { query } = require('../config/database');
const { HttpError } = require('../middleware/error.middleware');

const sanitize = (u) => u && ({
  id: u.id, email: u.email, phone: u.phone, role: u.role,
  firstName: u.first_name, lastName: u.last_name, avatarUrl: u.avatar_url,
  language: u.language, emailVerified: u.email_verified, phoneVerified: u.phone_verified,
  kycVerified: u.kyc_verified, createdAt: u.created_at,
});

exports.updateProfile = async (req, res, next) => {
  try {
    const { firstName, lastName, phone, language, avatarUrl } = req.body;
    const r = await query(
      `UPDATE users SET
         first_name = COALESCE($2, first_name),
         last_name  = COALESCE($3, last_name),
         phone      = COALESCE($4, phone),
         language   = COALESCE($5, language),
         avatar_url = COALESCE($6, avatar_url)
       WHERE id=$1 RETURNING *`,
      [req.user.sub, firstName, lastName, phone, language, avatarUrl],
    );
    res.json({ user: sanitize(r.rows[0]) });
  } catch (e) { next(e); }
};

exports.changePassword = async (req, res, next) => {
  try {
    const { currentPassword, newPassword } = req.body;
    const r = await query('SELECT password_hash FROM users WHERE id=$1', [req.user.sub]);
    if (!r.rows.length) throw new HttpError(404, 'Utilisateur introuvable');
    const ok = await bcrypt.compare(currentPassword || '', r.rows[0].password_hash);
    if (!ok) throw new HttpError(400, 'Mot de passe actuel incorrect');
    const hash = await bcrypt.hash(newPassword, 10);
    await query('UPDATE users SET password_hash=$1 WHERE id=$2', [hash, req.user.sub]);
    res.json({ ok: true });
  } catch (e) { next(e); }
};

exports.deleteAccount = async (req, res, next) => {
  try {
    await query('DELETE FROM users WHERE id=$1', [req.user.sub]);
    res.json({ ok: true });
  } catch (e) { next(e); }
};
