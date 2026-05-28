'use strict';

const { query, transaction } = require('../config/database');
const { HttpError } = require('../middleware/error.middleware');

const requireAgent = async (userSub) => {
  const r = await query('SELECT id FROM agents WHERE user_id=$1', [userSub]);
  if (!r.rows.length) throw new HttpError(403, 'Profil agent requis');
  return r.rows[0].id;
};

// Liste des biens de l'agent connecte
exports.myProperties = async (req, res, next) => {
  try {
    const agentId = await requireAgent(req.user.sub);
    const r = await query(`
      SELECT
        p.id, p.title, p.slug, p.price, p.currency, p.transaction_type, p.property_type,
        p.status, p.surface_m2, p.bedrooms, p.bathrooms, p.is_luxury,
        p.views_count, p.favorites_count, p.rating, p.reviews_count, p.created_at,
        c.name AS city,
        (SELECT url FROM property_images i WHERE i.property_id=p.id AND i.is_cover LIMIT 1) AS cover_url,
        (SELECT COUNT(*) FROM bookings WHERE property_id=p.id AND status IN ('confirmed','pending')) AS active_bookings,
        (SELECT COUNT(*) FROM visit_requests WHERE property_id=p.id AND status='requested') AS pending_visits
      FROM properties p
      LEFT JOIN cities c ON c.id = p.city_id
      WHERE p.agent_id = $1
      ORDER BY p.created_at DESC`, [agentId]);
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

// Statistiques globales agent
exports.stats = async (req, res, next) => {
  try {
    const agentId = await requireAgent(req.user.sub);
    const r = await query(`
      SELECT
        (SELECT COUNT(*) FROM properties WHERE agent_id=$1) AS total_listings,
        (SELECT COUNT(*) FROM properties WHERE agent_id=$1 AND status='available') AS active_listings,
        (SELECT COALESCE(SUM(views_count),0) FROM properties WHERE agent_id=$1) AS total_views,
        (SELECT COALESCE(SUM(favorites_count),0) FROM properties WHERE agent_id=$1) AS total_favorites,
        (SELECT COUNT(*) FROM bookings b JOIN properties p ON p.id=b.property_id WHERE p.agent_id=$1) AS total_bookings,
        (SELECT COALESCE(SUM(b.total_amount),0) FROM bookings b JOIN properties p ON p.id=b.property_id WHERE p.agent_id=$1 AND b.status IN ('confirmed','completed')) AS total_revenue,
        (SELECT COUNT(*) FROM visit_requests v JOIN properties p ON p.id=v.property_id WHERE p.agent_id=$1) AS total_visits,
        (SELECT AVG(rating) FROM reviews rv JOIN properties p ON p.id=rv.property_id WHERE p.agent_id=$1) AS avg_rating
    `, [agentId]);
    res.json({ data: r.rows[0] });
  } catch (e) { next(e); }
};

// Reservations recues sur tous mes biens
exports.incomingBookings = async (req, res, next) => {
  try {
    const agentId = await requireAgent(req.user.sub);
    const r = await query(`
      SELECT
        b.id, b.check_in, b.check_out, b.guests, b.total_amount, b.status, b.created_at,
        p.id AS property_id, p.title,
        u.first_name AS client_first_name, u.last_name AS client_last_name, u.phone, u.email
      FROM bookings b
      JOIN properties p ON p.id=b.property_id
      JOIN users u ON u.id=b.client_id
      WHERE p.agent_id=$1
      ORDER BY b.created_at DESC LIMIT 50`, [agentId]);
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.incomingVisits = async (req, res, next) => {
  try {
    const agentId = await requireAgent(req.user.sub);
    const r = await query(`
      SELECT
        v.id, v.requested_at, v.status, v.message, v.created_at,
        p.id AS property_id, p.title,
        u.first_name AS client_first_name, u.last_name AS client_last_name, u.phone, u.email
      FROM visit_requests v
      JOIN properties p ON p.id=v.property_id
      JOIN users u ON u.id=v.client_id
      WHERE p.agent_id=$1
      ORDER BY v.created_at DESC LIMIT 50`, [agentId]);
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

// CRUD bien
exports.createProperty = async (req, res, next) => {
  try {
    const agentId = await requireAgent(req.user.sub);
    const {
      title, description, transactionType, propertyType, price, surfaceM2, bedrooms, bathrooms,
      cityId, neighborhoodId, address, latitude, longitude, isLuxury,
    } = req.body;
    if (!title || !transactionType || !propertyType || price == null) {
      throw new HttpError(400, 'Champs requis manquants');
    }
    const slug = (title || 'bien').toLowerCase().replace(/[^a-z0-9]+/g, '-').slice(0, 200) + '-' + Date.now();
    const r = await query(`
      INSERT INTO properties(
        agent_id, title, slug, description, transaction_type, property_type, status,
        price, currency, surface_m2, bedrooms, bathrooms, is_luxury,
        city_id, neighborhood_id, address, latitude, longitude, published_at)
      VALUES ($1,$2,$3,$4,$5,$6,'pending',$7,'MAD',$8,$9,$10,$11,$12,$13,$14,$15,$16, now()) RETURNING *`,
      [agentId, title, slug, description, transactionType, propertyType,
       price, surfaceM2, bedrooms, bathrooms, !!isLuxury,
       cityId, neighborhoodId, address, latitude, longitude],
    );
    res.status(201).json({ data: r.rows[0] });
  } catch (e) { next(e); }
};

exports.updateProperty = async (req, res, next) => {
  try {
    const agentId = await requireAgent(req.user.sub);
    const fields = ['title','description','transaction_type','property_type','price','surface_m2','bedrooms','bathrooms','status','address','latitude','longitude','is_luxury'];
    const sets = []; const params = [req.params.id, agentId];
    for (const [k, v] of Object.entries(req.body)) {
      const snake = k.replace(/[A-Z]/g, (m) => '_' + m.toLowerCase());
      if (fields.includes(snake)) { params.push(v); sets.push(snake + '=$' + params.length); }
    }
    if (!sets.length) return res.json({ ok: true, unchanged: true });
    const r = await query(
      'UPDATE properties SET ' + sets.join(', ') + ' WHERE id=$1 AND agent_id=$2 RETURNING *',
      params,
    );
    if (!r.rows.length) throw new HttpError(404, 'Bien introuvable');
    res.json({ data: r.rows[0] });
  } catch (e) { next(e); }
};

exports.deleteProperty = async (req, res, next) => {
  try {
    const agentId = await requireAgent(req.user.sub);
    const r = await query(
      'DELETE FROM properties WHERE id=$1 AND agent_id=$2 RETURNING id',
      [req.params.id, agentId],
    );
    if (!r.rows.length) throw new HttpError(404, 'Bien introuvable');
    res.json({ ok: true });
  } catch (e) { next(e); }
};

// Reponse a un avis (sur les biens de l'agent)
exports.respondBooking = async (req, res, next) => {
  try {
    const agentId = await requireAgent(req.user.sub);
    const { action } = req.body; // 'accept' | 'reject'
    const status = action === 'accept' ? 'confirmed' : 'rejected';
    const out = await transaction(async (c) => {
      const r = await c.query(`
        UPDATE bookings SET status=$1
        WHERE id=$2 AND property_id IN (SELECT id FROM properties WHERE agent_id=$3)
        RETURNING *`, [status, req.params.id, agentId]);
      if (!r.rows.length) throw new HttpError(404, 'Reservation introuvable');
      if (status === 'confirmed') {
        await c.query(`
          UPDATE availability SET is_available=false
          WHERE property_id=$1 AND date >= $2 AND date < $3`,
          [r.rows[0].property_id, r.rows[0].check_in, r.rows[0].check_out]);
      }
      return r.rows[0];
    });
    res.json({ data: out });
  } catch (e) { next(e); }
};
