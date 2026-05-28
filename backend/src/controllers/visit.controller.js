'use strict';

const { query, transaction } = require('../config/database');
const { HttpError } = require('../middleware/error.middleware');

function parseVisitDate(value) {
  if (!value) throw new HttpError(400, 'requestedAt requis');
  const dt = new Date(value);
  if (Number.isNaN(dt.getTime())) throw new HttpError(400, 'Date de visite invalide');
  if (dt.getTime() < Date.now() + 60 * 60 * 1000) {
    throw new HttpError(400, 'Choisissez un créneau au moins 1 heure dans le futur');
  }
  return dt;
}

exports.create = async (req, res, next) => {
  try {
    const { propertyId, requestedAt, message } = req.body;
    if (!propertyId || !requestedAt) throw new HttpError(400, 'propertyId et requestedAt requis');
    const start = parseVisitDate(requestedAt);
    const end = new Date(start.getTime() + 45 * 60 * 1000);

    const result = await transaction(async (c) => {
      const prop = await c.query(`
        SELECT p.id, p.title, a.user_id AS agent_user_id
        FROM properties p
        LEFT JOIN agents a ON a.id = p.agent_id
        WHERE p.id=$1`, [propertyId]);
      if (!prop.rows.length) throw new HttpError(404, 'Bien introuvable');
      const agentUserId = prop.rows[0].agent_user_id || null;

      if (agentUserId) {
        const conflict = await c.query(`
          SELECT id FROM agent_appointments
          WHERE agent_user_id=$1
            AND status IN ('requested','accepted','rescheduled')
            AND starts_at < $3
            AND ends_at > $2
          LIMIT 1`, [agentUserId, start, end]);
        if (conflict.rows.length) throw new HttpError(409, 'Agent indisponible sur ce créneau');
      }

      const visit = await c.query(
        `INSERT INTO visit_requests(property_id, client_id, requested_at, message)
         VALUES ($1,$2,$3,$4) RETURNING *`,
        [propertyId, req.user.sub, start, message || null],
      );

      const appointment = await c.query(
        `INSERT INTO agent_appointments(property_id, client_id, agent_user_id, visit_id, starts_at, ends_at, message)
         VALUES ($1,$2,$3,$4,$5,$6,$7) RETURNING *`,
        [propertyId, req.user.sub, agentUserId, visit.rows[0].id, start, end, message || null],
      );

      return { ...visit.rows[0], appointment: appointment.rows[0] };
    });

    res.status(201).json({ data: result });
  } catch (e) { next(e); }
};

exports.mine = async (req, res, next) => {
  try {
    const r = await query(`
      SELECT v.*, p.title, p.slug, c.name AS city,
             aa.starts_at, aa.ends_at, aa.agent_user_id,
             (SELECT url FROM property_images WHERE property_id=p.id AND is_cover LIMIT 1) AS cover_url
      FROM visit_requests v
      JOIN properties p ON p.id = v.property_id
      LEFT JOIN cities c ON c.id = p.city_id
      LEFT JOIN agent_appointments aa ON aa.visit_id = v.id
      WHERE v.client_id = $1
      ORDER BY v.requested_at DESC`, [req.user.sub]);
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.agentAppointments = async (req, res, next) => {
  try {
    const r = await query(`
      SELECT aa.*, p.title AS property_title, u.first_name, u.last_name, u.phone
      FROM agent_appointments aa
      JOIN properties p ON p.id = aa.property_id
      JOIN users u ON u.id = aa.client_id
      WHERE aa.agent_user_id = $1
      ORDER BY aa.starts_at DESC`, [req.user.sub]);
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.cancel = async (req, res, next) => {
  try {
    const result = await transaction(async (c) => {
      const r = await c.query(
        `UPDATE visit_requests SET status='cancelled' WHERE id=$1 AND client_id=$2 RETURNING *`,
        [req.params.id, req.user.sub],
      );
      if (!r.rows.length) throw new HttpError(404, 'Demande introuvable');
      await c.query(
        `UPDATE agent_appointments SET status='cancelled' WHERE visit_id=$1 AND client_id=$2`,
        [req.params.id, req.user.sub],
      );
      return r.rows[0];
    });
    res.json({ data: result });
  } catch (e) { next(e); }
};
