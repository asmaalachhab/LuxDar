'use strict';

const bcrypt = require('bcryptjs');
const { validationResult } = require('express-validator');
const { query } = require('../config/database');
const env = require('../config/env');
const { HttpError } = require('../middleware/error.middleware');
const tokenService = require('../services/token.service');
const otpService = require('../services/otp.service');
const oauthService = require('../services/oauth.service');

const sanitize = (u) => u && ({
  id: u.id, email: u.email, phone: u.phone, role: u.role,
  firstName: u.first_name, lastName: u.last_name, avatarUrl: u.avatar_url,
  language: u.language, emailVerified: u.email_verified, phoneVerified: u.phone_verified,
  kycVerified: u.kyc_verified, createdAt: u.created_at,
});

const check = (req) => {
  const errs = validationResult(req);
  if (!errs.isEmpty()) throw new HttpError(400, 'Validation', errs.array());
};

exports.register = async (req, res, next) => {
  try {
    check(req);
    const { email, password, firstName, lastName, phone, role } = req.body;
    const exists = await query('SELECT 1 FROM users WHERE email=$1', [email]);
    if (exists.rows.length) throw new HttpError(409, 'Email deja utilise');
    const hash = await bcrypt.hash(password, 10);
    const safeRole = ['client', 'agent', 'owner'].includes(role) ? role : 'client';
    const r = await query(
      'INSERT INTO users(email, password_hash, first_name, last_name, phone, role) VALUES ($1,$2,$3,$4,$5,$6) RETURNING *',
      [email, hash, firstName, lastName, phone, safeRole],
    );
    const user = r.rows[0];
    const otp = await otpService.create({ userId: user.id, channel: 'email', purpose: 'verify_email' });
    const access = tokenService.signAccess(user);
    const refresh = await tokenService.issueRefresh(user.id, { userAgent: req.get('user-agent'), ip: req.ip });
    res.status(201).json({
      user: sanitize(user),
      accessToken: access,
      refreshToken: refresh,
      otp: env.env === 'production' ? undefined : otp,
    });
  } catch (e) { next(e); }
};

exports.login = async (req, res, next) => {
  try {
    check(req);
    const { email, password } = req.body;
    const r = await query('SELECT * FROM users WHERE email=$1', [email]);
    if (!r.rows.length) throw new HttpError(401, 'Identifiants invalides');
    const user = r.rows[0];
    if (!user.is_active) throw new HttpError(403, 'Compte desactive');
    const ok = user.password_hash && await bcrypt.compare(password, user.password_hash);
    if (!ok) throw new HttpError(401, 'Identifiants invalides');
    await query('UPDATE users SET last_login_at = now() WHERE id=$1', [user.id]);
    const access = tokenService.signAccess(user);
    const refresh = await tokenService.issueRefresh(user.id, { userAgent: req.get('user-agent'), ip: req.ip });
    res.json({ user: sanitize(user), accessToken: access, refreshToken: refresh });
  } catch (e) { next(e); }
};

exports.refresh = async (req, res, next) => {
  try {
    const { refreshToken } = req.body;
    if (!refreshToken) throw new HttpError(400, 'refreshToken manquant');
    const rotated = await tokenService.rotateRefresh(refreshToken, { userAgent: req.get('user-agent'), ip: req.ip });
    if (!rotated) throw new HttpError(401, 'Refresh token invalide ou expiré');
    const r = await query('SELECT * FROM users WHERE id=$1', [rotated.userId]);
    if (!r.rows.length || !r.rows[0].is_active) throw new HttpError(401, 'Compte introuvable ou désactivé');
    const access = tokenService.signAccess(r.rows[0]);
    res.json({ user: sanitize(r.rows[0]), accessToken: access, refreshToken: rotated.refreshToken });
  } catch (e) { next(e); }
};

exports.logout = async (req, res, next) => {
  try {
    const { refreshToken } = req.body;
    if (refreshToken) await tokenService.revokeRefresh(refreshToken);
    res.json({ ok: true });
  } catch (e) { next(e); }
};

exports.me = async (req, res, next) => {
  try {
    const r = await query('SELECT * FROM users WHERE id=$1', [req.user.sub]);
    if (!r.rows.length) throw new HttpError(404, 'Utilisateur introuvable');
    res.json({ user: sanitize(r.rows[0]) });
  } catch (e) { next(e); }
};

exports.forgotPassword = async (req, res, next) => {
  try {
    const { email } = req.body;
    const r = await query('SELECT id FROM users WHERE email=$1', [email]);
    if (r.rows.length) {
      const otp = await otpService.create({ userId: r.rows[0].id, channel: 'email', purpose: 'reset_password' });
      return res.json({ ok: true, otp: env.env === 'production' ? undefined : otp });
    }
    res.json({ ok: true });
  } catch (e) { next(e); }
};

exports.resetPassword = async (req, res, next) => {
  try {
    const { email, code, password } = req.body;
    const r = await query('SELECT id FROM users WHERE email=$1', [email]);
    if (!r.rows.length) throw new HttpError(400, 'Code ou email invalide');
    const userId = r.rows[0].id;
    const ok = await otpService.verify({ userId, purpose: 'reset_password', code });
    if (!ok) throw new HttpError(400, 'Code OTP invalide ou expire');
    const hash = await bcrypt.hash(password, 10);
    await query('UPDATE users SET password_hash=$1 WHERE id=$2', [hash, userId]);
    await tokenService.revokeAllForUser(userId);
    res.json({ ok: true });
  } catch (e) { next(e); }
};


exports.sendEmailOtp = async (req, res, next) => {
  try {
    const otp = await otpService.create({ userId: req.user.sub, channel: 'email', purpose: 'verify_email' });
    res.json({ ok: true, otp: env.env === 'production' ? undefined : otp });
  } catch (e) { next(e); }
};

exports.verifyEmail = async (req, res, next) => {
  try {
    const { code } = req.body;
    const userId = req.user.sub;
    const ok = await otpService.verify({ userId, purpose: 'verify_email', code });
    if (!ok) throw new HttpError(400, 'Code OTP invalide ou expire');
    await query('UPDATE users SET email_verified = TRUE WHERE id=$1', [userId]);
    res.json({ ok: true });
  } catch (e) { next(e); }
};

exports.sendPhoneOtp = async (req, res, next) => {
  try {
    const otp = await otpService.create({ userId: req.user.sub, channel: 'sms', purpose: 'verify_phone' });
    res.json({ ok: true, otp: env.env === 'production' ? undefined : otp });
  } catch (e) { next(e); }
};

exports.verifyPhone = async (req, res, next) => {
  try {
    const { code } = req.body;
    const ok = await otpService.verify({ userId: req.user.sub, purpose: 'verify_phone', code });
    if (!ok) throw new HttpError(400, 'Code OTP invalide ou expire');
    await query('UPDATE users SET phone_verified = TRUE WHERE id=$1', [req.user.sub]);
    res.json({ ok: true });
  } catch (e) { next(e); }
};

async function _upsertOAuthUser({ provider, payload, role }) {
  const email = payload.email;
  if (!email) throw new HttpError(400, 'Email absent du profil OAuth');
  const found = await query('SELECT * FROM users WHERE email=$1', [email]);
  if (found.rows.length) {
    const u = found.rows[0];
    if (provider === 'google' && !u.google_id) {
      await query('UPDATE users SET google_id=$1, email_verified=TRUE WHERE id=$2', [payload.sub, u.id]);
    }
    if (provider === 'apple' && !u.apple_id) {
      await query('UPDATE users SET apple_id=$1, email_verified=TRUE WHERE id=$2', [payload.sub, u.id]);
    }
    return u;
  }
  const col = provider === 'google' ? 'google_id' : 'apple_id';
  const r = await query(
    'INSERT INTO users(email, first_name, last_name, role, email_verified, ' + col + ') VALUES ($1,$2,$3,$4,TRUE,$5) RETURNING *',
    [email, payload.given_name || payload.name || null, payload.family_name || null, role || 'client', payload.sub],
  );
  return r.rows[0];
}

exports.oauthGoogle = async (req, res, next) => {
  try {
    const { idToken, role } = req.body;
    if (!idToken) throw new HttpError(400, 'idToken requis');
    const payload = await oauthService.verifyGoogle(idToken, env.oauth.googleClientId);
    const user = await _upsertOAuthUser({ provider: 'google', payload, role });
    const access = tokenService.signAccess(user);
    const refresh = await tokenService.issueRefresh(user.id, { userAgent: req.get('user-agent'), ip: req.ip });
    res.json({ user: sanitize(user), accessToken: access, refreshToken: refresh });
  } catch (e) { next(e); }
};

exports.oauthApple = async (req, res, next) => {
  try {
    const { idToken, role } = req.body;
    if (!idToken) throw new HttpError(400, 'idToken requis');
    const payload = await oauthService.verifyApple(idToken, env.oauth.appleClientId);
    const user = await _upsertOAuthUser({ provider: 'apple', payload, role });
    const access = tokenService.signAccess(user);
    const refresh = await tokenService.issueRefresh(user.id, { userAgent: req.get('user-agent'), ip: req.ip });
    res.json({ user: sanitize(user), accessToken: access, refreshToken: refresh });
  } catch (e) { next(e); }
};
