'use strict';

const { query } = require('../config/database');
const { HttpError } = require('../middleware/error.middleware');

exports.stats = async (req, res, next) => {
  try {
    const r = await query(`
      SELECT
        (SELECT COUNT(*) FROM users) AS total_users,
        (SELECT COUNT(*) FROM users WHERE role='client') AS total_clients,
        (SELECT COUNT(*) FROM users WHERE role IN ('agent','owner')) AS total_agents,
        (SELECT COUNT(*) FROM properties) AS total_properties,
        (SELECT COUNT(*) FROM properties WHERE status='available') AS active_properties,
        (SELECT COUNT(*) FROM properties WHERE status='pending') AS pending_properties,
        (SELECT COUNT(*) FROM bookings) AS total_bookings,
        (SELECT COALESCE(SUM(total_amount),0) FROM bookings WHERE status IN ('confirmed','completed')) AS total_revenue,
        (SELECT COUNT(*) FROM reports WHERE resolved=FALSE) AS pending_reports
    `);
    res.json({ data: r.rows[0] });
  } catch (e) { next(e); }
};

exports.users = async (req, res, next) => {
  try {
    const q = req.query.q ? '%' + req.query.q + '%' : null;
    const params = q ? [q] : [];
    const where = q ? 'WHERE email ILIKE $1 OR first_name ILIKE $1 OR last_name ILIKE $1' : '';
    const r = await query(`
      SELECT id, email, phone, role, first_name, last_name, email_verified, phone_verified,
             is_active, last_login_at, created_at
      FROM users ${where}
      ORDER BY created_at DESC LIMIT 100`, params);
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.toggleUserActive = async (req, res, next) => {
  try {
    const r = await query(
      `UPDATE users SET is_active = NOT is_active WHERE id=$1 RETURNING id, is_active`,
      [req.params.id],
    );
    if (!r.rows.length) throw new HttpError(404, 'Utilisateur introuvable');
    res.json({ data: r.rows[0] });
  } catch (e) { next(e); }
};

exports.pendingProperties = async (req, res, next) => {
  try {
    const r = await query(`
      SELECT p.id, p.title, p.transaction_type, p.property_type, p.price, p.created_at,
             u.first_name AS agent_first_name, u.last_name AS agent_last_name,
             (SELECT url FROM property_images i WHERE i.property_id=p.id AND i.is_cover LIMIT 1) AS cover_url
      FROM properties p
      LEFT JOIN agents a ON a.id = p.agent_id
      LEFT JOIN users u ON u.id = a.user_id
      WHERE p.status = 'pending'
      ORDER BY p.created_at DESC LIMIT 100`);
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.validateProperty = async (req, res, next) => {
  try {
    const { action } = req.body; // 'approve' | 'reject'
    const status = action === 'approve' ? 'available' : 'archived';
    const r = await query(
      `UPDATE properties SET status=$1 WHERE id=$2 RETURNING *`,
      [status, req.params.id],
    );
    if (!r.rows.length) throw new HttpError(404, 'Bien introuvable');
    res.json({ data: r.rows[0] });
  } catch (e) { next(e); }
};

exports.reports = async (req, res, next) => {
  try {
    const r = await query(`
      SELECT r.id, r.reason, r.details, r.resolved, r.created_at,
             p.id AS property_id, p.title AS property_title,
             u.id AS user_id, u.email AS user_email
      FROM reports r
      LEFT JOIN properties p ON p.id = r.property_id
      LEFT JOIN users u      ON u.id = r.user_id
      ORDER BY r.resolved, r.created_at DESC LIMIT 100`);
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.resolveReport = async (req, res, next) => {
  try {
    const r = await query(
      `UPDATE reports SET resolved=TRUE WHERE id=$1 RETURNING *`, [req.params.id],
    );
    if (!r.rows.length) throw new HttpError(404, 'Signalement introuvable');
    res.json({ data: r.rows[0] });
  } catch (e) { next(e); }
};

// Top villes par activite
exports.heatmap = async (req, res, next) => {
  try {
    const r = await query(`
      SELECT c.name AS city,
             (SELECT COUNT(*) FROM properties WHERE city_id=c.id) AS properties,
             (SELECT COUNT(*) FROM bookings b JOIN properties p ON p.id=b.property_id WHERE p.city_id=c.id) AS bookings,
             (SELECT COALESCE(SUM(p.views_count),0) FROM properties p WHERE p.city_id=c.id) AS views
      FROM cities c ORDER BY views DESC LIMIT 12`);
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};
