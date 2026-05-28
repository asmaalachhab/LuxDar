'use strict';

const { query } = require('../config/database');
const { emitToUser } = require('../services/socket.service');

exports.mine = async (req, res, next) => {
  try {
    const limit = Math.min(Number(req.query.limit || 50), 100);
    const unreadOnly = req.query.unread === 'true';
    const r = await query(
      `SELECT id, type, title, body, data, read_at, created_at
       FROM notifications
       WHERE user_id=$1 ${unreadOnly ? 'AND read_at IS NULL' : ''}
       ORDER BY created_at DESC
       LIMIT $2`,
      [req.user.sub, limit],
    );
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.unreadCount = async (req, res, next) => {
  try {
    const r = await query(
      `SELECT COUNT(*)::int AS unread FROM notifications WHERE user_id=$1 AND read_at IS NULL`,
      [req.user.sub],
    );
    res.json({ unread: r.rows[0].unread });
  } catch (e) { next(e); }
};

exports.markRead = async (req, res, next) => {
  try {
    const r = await query(
      `UPDATE notifications SET read_at=COALESCE(read_at, now())
       WHERE id=$1 AND user_id=$2 RETURNING *`,
      [req.params.id, req.user.sub],
    );
    emitToUser(req.user.sub, 'notification:read', { id: req.params.id });
    res.json({ data: r.rows[0] || null });
  } catch (e) { next(e); }
};

exports.markAllRead = async (req, res, next) => {
  try {
    await query(
      `UPDATE notifications SET read_at=COALESCE(read_at, now()) WHERE user_id=$1 AND read_at IS NULL`,
      [req.user.sub],
    );
    emitToUser(req.user.sub, 'notification:allRead', { ok: true });
    res.json({ ok: true });
  } catch (e) { next(e); }
};
