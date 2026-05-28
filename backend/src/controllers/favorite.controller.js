'use strict';

const { query, transaction } = require('../config/database');
const { HttpError } = require('../middleware/error.middleware');
const { createNotification } = require('../services/socket.service');

// Listes
exports.lists = async (req, res, next) => {
  try {
    const r = await query(
      `SELECT l.id, l.name, l.is_default, l.created_at,
              (SELECT COUNT(*) FROM favorites WHERE user_id=$1 AND list_id=l.id) AS items_count
       FROM favorite_lists l WHERE l.user_id=$1 ORDER BY l.is_default DESC, l.created_at`,
      [req.user.sub],
    );
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.createList = async (req, res, next) => {
  try {
    const { name } = req.body;
    if (!name) throw new HttpError(400, 'name requis');
    const r = await query(
      `INSERT INTO favorite_lists(user_id, name, is_default) VALUES ($1,$2,FALSE) RETURNING *`,
      [req.user.sub, name],
    );
    res.status(201).json({ data: r.rows[0] });
  } catch (e) { next(e); }
};

exports.renameList = async (req, res, next) => {
  try {
    const { name } = req.body;
    const r = await query(
      `UPDATE favorite_lists SET name=$1 WHERE id=$2 AND user_id=$3 RETURNING *`,
      [name, req.params.id, req.user.sub],
    );
    if (!r.rows.length) throw new HttpError(404, 'Liste introuvable');
    res.json({ data: r.rows[0] });
  } catch (e) { next(e); }
};

exports.deleteList = async (req, res, next) => {
  try {
    const r = await query(
      `DELETE FROM favorite_lists WHERE id=$1 AND user_id=$2 AND is_default=FALSE RETURNING id`,
      [req.params.id, req.user.sub],
    );
    if (!r.rows.length) throw new HttpError(404, 'Liste introuvable ou par defaut');
    res.json({ ok: true });
  } catch (e) { next(e); }
};

// Toggle ajout/retrait
exports.toggle = async (req, res, next) => {
  try {
    const { propertyId, listId } = req.body;
    if (!propertyId) throw new HttpError(400, 'propertyId requis');
    const result = await transaction(async (c) => {
      const exists = await c.query(
        `SELECT 1 FROM favorites WHERE user_id=$1 AND property_id=$2`,
        [req.user.sub, propertyId],
      );
      if (exists.rows.length) {
        await c.query(`DELETE FROM favorites WHERE user_id=$1 AND property_id=$2`,
          [req.user.sub, propertyId]);
        await c.query(`UPDATE properties SET favorites_count = GREATEST(favorites_count - 1, 0) WHERE id=$1`,
          [propertyId]);
        return { favorited: false };
      }
      // Liste cible : celle fournie, sinon par defaut
      let targetList = listId;
      if (!targetList) {
        const def = await c.query(
          `SELECT id FROM favorite_lists WHERE user_id=$1 AND is_default=TRUE LIMIT 1`,
          [req.user.sub],
        );
        if (def.rows.length) targetList = def.rows[0].id;
        else {
          const nl = await c.query(
            `INSERT INTO favorite_lists(user_id, name, is_default) VALUES ($1,'Mes favoris',TRUE) RETURNING id`,
            [req.user.sub],
          );
          targetList = nl.rows[0].id;
        }
      }
      await c.query(
        `INSERT INTO favorites(user_id, property_id, list_id) VALUES ($1,$2,$3) ON CONFLICT DO NOTHING`,
        [req.user.sub, propertyId, targetList],
      );
      await c.query(`UPDATE properties SET favorites_count = favorites_count + 1 WHERE id=$1`,
        [propertyId]);
      return { favorited: true, listId: targetList };
    });
    if (result.favorited) {
      await createNotification({
        userId: req.user.sub,
        type: 'favorite',
        title: 'Bien ajoute aux favoris',
        body: 'Votre favori a ete enregistre.',
        data: { propertyId, listId: result.listId || null },
      });
    }
    res.json(result);
  } catch (e) { next(e); }
};

// Tous les favoris de l'utilisateur (optionnellement filtrés par liste)
exports.mine = async (req, res, next) => {
  try {
    const params = [req.user.sub];
    let extra = '';
    if (req.query.listId) { params.push(req.query.listId); extra = `AND f.list_id = $${params.length}`; }
    const r = await query(`
      SELECT
        p.id, p.title, p.slug, p.price, p.currency, p.transaction_type, p.property_type,
        p.surface_m2, p.bedrooms, p.bathrooms, p.is_luxury, p.latitude, p.longitude,
        c.name AS city, n.name AS neighborhood,
        (SELECT url FROM property_images i WHERE i.property_id = p.id AND i.is_cover LIMIT 1) AS cover_url,
        f.created_at AS favorited_at, f.updated_at AS favorite_updated_at, f.list_id, f.note
      FROM favorites f
      JOIN properties p ON p.id = f.property_id
      LEFT JOIN cities c        ON c.id = p.city_id
      LEFT JOIN neighborhoods n ON n.id = p.neighborhood_id
      WHERE f.user_id = $1 ${extra}
      ORDER BY f.created_at DESC
    `, params);
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.ids = async (req, res, next) => {
  try {
    const r = await query(`SELECT property_id FROM favorites WHERE user_id=$1`, [req.user.sub]);
    res.json({ data: r.rows.map((x) => x.property_id) });
  } catch (e) { next(e); }
};

exports.moveToList = async (req, res, next) => {
  try {
    const { propertyId, listId } = req.body;
    const r = await query(
      `UPDATE favorites SET list_id=$1 WHERE user_id=$2 AND property_id=$3 RETURNING *`,
      [listId, req.user.sub, propertyId],
    );
    if (!r.rows.length) throw new HttpError(404, 'Favori introuvable');
    res.json({ data: r.rows[0] });
  } catch (e) { next(e); }
};

exports.updateFavorite = async (req, res, next) => {
  try {
    const { propertyId, listId, note } = req.body;
    if (!propertyId) throw new HttpError(400, 'propertyId requis');
    const r = await query(
      `UPDATE favorites
       SET list_id = COALESCE($1, list_id), note = COALESCE($2, note)
       WHERE user_id=$3 AND property_id=$4 RETURNING *`,
      [listId || null, note === undefined ? null : note, req.user.sub, propertyId],
    );
    if (!r.rows.length) throw new HttpError(404, 'Favori introuvable');
    res.json({ data: r.rows[0] });
  } catch (e) { next(e); }
};

exports.remove = async (req, res, next) => {
  try {
    const r = await transaction(async (c) => {
      const out = await c.query(
        `DELETE FROM favorites WHERE user_id=$1 AND property_id=$2 RETURNING property_id`,
        [req.user.sub, req.params.propertyId],
      );
      if (out.rows.length) {
        await c.query(`UPDATE properties SET favorites_count = GREATEST(favorites_count - 1, 0) WHERE id=$1`,
          [req.params.propertyId]);
      }
      return out;
    });
    if (!r.rows.length) throw new HttpError(404, 'Favori introuvable');
    res.json({ ok: true });
  } catch (e) { next(e); }
};
