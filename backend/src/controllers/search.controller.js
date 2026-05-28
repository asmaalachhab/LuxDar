'use strict';

const { query } = require('../config/database');

exports.history = async (req, res, next) => {
  try {
    const r = await query(
      `SELECT id, query, filters, created_at FROM search_history
       WHERE user_id=$1 ORDER BY created_at DESC LIMIT 20`,
      [req.user.sub],
    );
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.add = async (req, res, next) => {
  try {
    const { query: q, filters } = req.body;
    const r = await query(
      `INSERT INTO search_history(user_id, query, filters) VALUES ($1,$2,$3) RETURNING *`,
      [req.user.sub, q || null, filters || null],
    );
    res.json({ data: r.rows[0] });
  } catch (e) { next(e); }
};

exports.clear = async (req, res, next) => {
  try {
    await query(`DELETE FROM search_history WHERE user_id=$1`, [req.user.sub]);
    res.json({ ok: true });
  } catch (e) { next(e); }
};

// Auto-complétion Phase 2 : villes, quartiers, adresses et biens.
exports.autocomplete = async (req, res, next) => {
  try {
    const q = String(req.query.q || '').trim();
    if (q.length < 2) return res.json({ data: [] });
    const term = `%${q}%`;
    const r = await query(`
      SELECT 'city' AS kind, c.id::text AS id, c.name, NULL::text AS city_name, NULL::text AS property_id
      FROM cities c
      WHERE c.name ILIKE $1

      UNION ALL

      SELECT 'neighborhood' AS kind, n.id::text AS id, n.name, c.name AS city_name, NULL::text AS property_id
      FROM neighborhoods n
      JOIN cities c ON c.id = n.city_id
      WHERE n.name ILIKE $1

      UNION ALL

      SELECT DISTINCT 'address' AS kind, p.id::text AS id, p.address AS name, c.name AS city_name, p.id::text AS property_id
      FROM properties p
      LEFT JOIN cities c ON c.id = p.city_id
      WHERE p.status = 'available' AND p.address ILIKE $1

      UNION ALL

      SELECT 'property' AS kind, p.id::text AS id, p.title AS name, c.name AS city_name, p.id::text AS property_id
      FROM properties p
      LEFT JOIN cities c ON c.id = p.city_id
      WHERE p.status = 'available' AND p.title ILIKE $1

      LIMIT 16
    `, [term]);
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};
