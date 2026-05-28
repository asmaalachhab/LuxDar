'use strict';

const { query, transaction } = require('../config/database');
const { HttpError } = require('../middleware/error.middleware');
const { createNotification } = require('../services/socket.service');

const recompute = async (c, propertyId) => {
  await c.query(`
    UPDATE properties p SET
      rating = COALESCE((SELECT AVG(rating)::numeric(3,2) FROM reviews WHERE property_id=$1), 0),
      reviews_count = (SELECT COUNT(*) FROM reviews WHERE property_id=$1)
    WHERE p.id=$1`, [propertyId]);
};

exports.byProperty = async (req, res, next) => {
  try {
    const r = await query(`
      SELECT
        rv.id, rv.rating, rv.cleanliness, rv.location, rv.communication, rv.value,
        rv.comment, rv.reply, rv.created_at,
        u.first_name, u.last_name, u.avatar_url
      FROM reviews rv
      JOIN users u ON u.id = rv.author_id
      WHERE rv.property_id = $1
      ORDER BY rv.created_at DESC`, [req.params.id]);
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.create = async (req, res, next) => {
  try {
    const { propertyId, rating, cleanliness, location, communication, value, comment } = req.body;
    if (!propertyId || rating == null) throw new HttpError(400, 'propertyId et rating requis');
    const out = await transaction(async (c) => {
      const r = await c.query(
        `INSERT INTO reviews(property_id, author_id, rating, cleanliness, location, communication, value, comment)
         VALUES ($1,$2,$3,$4,$5,$6,$7,$8) RETURNING *`,
        [propertyId, req.user.sub, rating, cleanliness, location, communication, value, comment || null],
      );
      await recompute(c, propertyId);
      return r.rows[0];
    });
    const owner = await query(`
      SELECT a.user_id FROM properties p JOIN agents a ON a.id=p.agent_id WHERE p.id=$1`,
      [propertyId]);
    if (owner.rows.length && owner.rows[0].user_id !== req.user.sub) {
      await createNotification({
        userId: owner.rows[0].user_id,
        type: 'review',
        title: 'Nouvel avis utilisateur',
        body: comment ? String(comment).slice(0, 160) : `Note ${rating}/5`,
        data: { propertyId, reviewId: out.id },
      });
    }
    res.status(201).json({ data: out });
  } catch (e) { next(e); }
};

exports.reply = async (req, res, next) => {
  try {
    const { reply } = req.body;
    // Seul l'agent du bien peut repondre
    const r = await query(`
      UPDATE reviews SET reply=$1
      WHERE id=$2
        AND property_id IN (
          SELECT id FROM properties WHERE agent_id IN (
            SELECT id FROM agents WHERE user_id=$3
          )
        )
      RETURNING *`, [reply, req.params.id, req.user.sub]);
    if (!r.rows.length) throw new HttpError(403, 'Action non autorisee');
    res.json({ data: r.rows[0] });
  } catch (e) { next(e); }
};

exports.remove = async (req, res, next) => {
  try {
    const out = await transaction(async (c) => {
      const r = await c.query(
        `DELETE FROM reviews WHERE id=$1 AND author_id=$2 RETURNING property_id`,
        [req.params.id, req.user.sub],
      );
      if (!r.rows.length) throw new HttpError(404, 'Avis introuvable');
      await recompute(c, r.rows[0].property_id);
      return r.rows[0];
    });
    res.json({ ok: true, propertyId: out.property_id });
  } catch (e) { next(e); }
};


exports.mine = async (req, res, next) => {
  try {
    const r = await query(`
      SELECT rv.*, p.title AS property_title,
        (SELECT url FROM property_images WHERE property_id=rv.property_id AND is_cover LIMIT 1) AS cover_url
      FROM reviews rv
      JOIN properties p ON p.id=rv.property_id
      WHERE rv.author_id=$1
      ORDER BY rv.created_at DESC`, [req.user.sub]);
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.canReview = async (req, res, next) => {
  try {
    const r = await query(`
      SELECT EXISTS (
        SELECT 1 FROM bookings
        WHERE user_id=$1 AND property_id=$2 AND status IN ('confirmed','completed')
      ) AS can_review,
      EXISTS (SELECT 1 FROM reviews WHERE author_id=$1 AND property_id=$2) AS already_reviewed`,
      [req.user.sub, req.params.propertyId]);
    res.json(r.rows[0]);
  } catch (e) { next(e); }
};
