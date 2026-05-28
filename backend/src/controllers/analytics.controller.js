'use strict';

const { query } = require('../config/database');
const { HttpError } = require('../middleware/error.middleware');

const toInt = (v) => Number.parseInt(v || 0, 10);
const toFloat = (v) => Number.parseFloat(v || 0);

const agentIdForUser = async (userId) => {
  const r = await query('SELECT id FROM agents WHERE user_id=$1', [userId]);
  return r.rows[0]?.id || null;
};

const scopeWhere = async (req) => {
  if (req.user.role === 'admin') return { where: 'TRUE', params: [] };
  if (req.user.role === 'agent' || req.user.role === 'owner') {
    const agentId = await agentIdForUser(req.user.sub);
    if (!agentId) throw new HttpError(403, 'Profil agent requis');
    return { where: 'p.agent_id = $1', params: [agentId] };
  }
  return { where: 'TRUE', params: [] };
};

exports.trackPropertyView = async (req, res, next) => {
  try {
    const { propertyId } = req.params;
    await query('UPDATE properties SET views_count = COALESCE(views_count,0) + 1 WHERE id=$1', [propertyId]);
    await query(`
      INSERT INTO analytics_events(user_id, property_id, event_type, metadata)
      VALUES ($1, $2, 'property_view', $3::jsonb)
    `, [req.user?.sub || null, propertyId, JSON.stringify({ source: req.body?.source || 'mobile' })]);
    res.json({ ok: true });
  } catch (e) { next(e); }
};

exports.overview = async (req, res, next) => {
  try {
    const scope = await scopeWhere(req);
    const stats = await query(`
      SELECT
        COUNT(DISTINCT p.id)::int AS total_properties,
        COALESCE(SUM(p.views_count),0)::int AS total_views,
        COALESCE(SUM(p.favorites_count),0)::int AS total_favorites,
        COALESCE(AVG(NULLIF(p.rating,0)),0)::numeric(4,2) AS avg_rating,
        COUNT(DISTINCT b.id)::int AS total_bookings,
        COALESCE(SUM(CASE WHEN b.status IN ('confirmed','completed') THEN b.total_amount ELSE 0 END),0)::numeric(14,2) AS booking_revenue,
        COUNT(DISTINCT v.id)::int AS visit_requests,
        COUNT(DISTINCT r.id)::int AS reviews_count
      FROM properties p
      LEFT JOIN bookings b ON b.property_id = p.id
      LEFT JOIN visit_requests v ON v.property_id = p.id
      LEFT JOIN reviews r ON r.property_id = p.id
      WHERE ${scope.where}
    `, scope.params);

    const payments = await query(`
      SELECT COALESCE(SUM(pay.amount),0)::numeric(14,2) AS paid_revenue,
             COUNT(pay.id)::int AS paid_payments
      FROM payments pay
      LEFT JOIN bookings b ON b.id = pay.booking_id
      LEFT JOIN properties p ON p.id = b.property_id
      WHERE pay.status IN ('succeeded','completed','paid')
      AND ${scope.where.replaceAll('p.', 'p.')}
    `, scope.params);

    res.json({ data: { ...stats.rows[0], ...payments.rows[0] } });
  } catch (e) { next(e); }
};

exports.trends = async (req, res, next) => {
  try {
    const days = Math.min(Math.max(toInt(req.query.days) || 30, 7), 365);
    const scope = await scopeWhere(req);
    const r = await query(`
      WITH series AS (
        SELECT generate_series(current_date - ($${scope.params.length + 1}::int - 1), current_date, interval '1 day')::date AS day
      ), scoped_properties AS (
        SELECT p.id FROM properties p WHERE ${scope.where}
      )
      SELECT s.day,
        COUNT(DISTINCT b.id)::int AS bookings,
        COALESCE(SUM(CASE WHEN b.status IN ('confirmed','completed') THEN b.total_amount ELSE 0 END),0)::numeric(14,2) AS revenue,
        COUNT(DISTINCT (f.property_id::text || '-' || f.user_id::text))::int AS favorites,
        COUNT(DISTINCT rv.id)::int AS reviews,
        COUNT(DISTINCT v.id)::int AS visits,
        COUNT(DISTINCT ae.id)::int AS views
      FROM series s
      LEFT JOIN scoped_properties sp ON TRUE
      LEFT JOIN bookings b ON b.property_id=sp.id AND b.created_at::date=s.day
      LEFT JOIN favorites f ON f.property_id=sp.id AND f.created_at::date=s.day
      LEFT JOIN reviews rv ON rv.property_id=sp.id AND rv.created_at::date=s.day
      LEFT JOIN visit_requests v ON v.property_id=sp.id AND v.created_at::date=s.day
      LEFT JOIN analytics_events ae ON ae.property_id=sp.id AND ae.event_type='property_view' AND ae.created_at::date=s.day
      GROUP BY s.day ORDER BY s.day
    `, [...scope.params, days]);
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.heatmap = async (req, res, next) => {
  try {
    const scope = await scopeWhere(req);
    const r = await query(`
      SELECT
        p.id, p.title, p.latitude, p.longitude, p.price, p.transaction_type,
        c.name AS city, n.name AS neighborhood,
        COALESCE(p.views_count,0)::int AS views,
        COALESCE(p.favorites_count,0)::int AS favorites,
        COUNT(DISTINCT b.id)::int AS bookings,
        (COALESCE(p.views_count,0) + COALESCE(p.favorites_count,0) * 3 + COUNT(DISTINCT b.id) * 8)::int AS intensity
      FROM properties p
      LEFT JOIN cities c ON c.id=p.city_id
      LEFT JOIN neighborhoods n ON n.id=p.neighborhood_id
      LEFT JOIN bookings b ON b.property_id=p.id
      WHERE p.latitude IS NOT NULL AND p.longitude IS NOT NULL AND ${scope.where}
      GROUP BY p.id, c.name, n.name
      ORDER BY intensity DESC, views DESC LIMIT 120
    `, scope.params);
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.topProperties = async (req, res, next) => {
  try {
    const scope = await scopeWhere(req);
    const r = await query(`
      SELECT p.id, p.title, p.price, p.transaction_type, p.property_type,
             c.name AS city,
             COALESCE(p.views_count,0)::int AS views,
             COALESCE(p.favorites_count,0)::int AS favorites,
             COALESCE(p.rating,0)::numeric(3,2) AS rating,
             COUNT(DISTINCT b.id)::int AS bookings,
             COALESCE(SUM(CASE WHEN b.status IN ('confirmed','completed') THEN b.total_amount ELSE 0 END),0)::numeric(14,2) AS revenue,
             (SELECT url FROM property_images i WHERE i.property_id=p.id AND i.is_cover LIMIT 1) AS cover_url
      FROM properties p
      LEFT JOIN cities c ON c.id=p.city_id
      LEFT JOIN bookings b ON b.property_id=p.id
      WHERE ${scope.where}
      GROUP BY p.id, c.name
      ORDER BY revenue DESC, bookings DESC, views DESC LIMIT 20
    `, scope.params);
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.cityStats = async (req, res, next) => {
  try {
    const scope = await scopeWhere(req);
    const r = await query(`
      SELECT c.name AS city,
             COUNT(DISTINCT p.id)::int AS properties,
             COALESCE(SUM(p.views_count),0)::int AS views,
             COALESCE(SUM(p.favorites_count),0)::int AS favorites,
             COUNT(DISTINCT b.id)::int AS bookings,
             COALESCE(SUM(CASE WHEN b.status IN ('confirmed','completed') THEN b.total_amount ELSE 0 END),0)::numeric(14,2) AS revenue,
             COALESCE(AVG(p.price),0)::numeric(14,2) AS avg_price
      FROM properties p
      LEFT JOIN cities c ON c.id=p.city_id
      LEFT JOIN bookings b ON b.property_id=p.id
      WHERE ${scope.where}
      GROUP BY c.name
      ORDER BY revenue DESC, views DESC LIMIT 20
    `, scope.params);
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.dashboard = async (req, res, next) => {
  try {
    const scope = await scopeWhere(req);
    const [overview, top, cities, heat] = await Promise.all([
      query(`
        SELECT COUNT(DISTINCT p.id)::int AS total_properties,
               COALESCE(SUM(p.views_count),0)::int AS total_views,
               COALESCE(SUM(p.favorites_count),0)::int AS total_favorites,
               COUNT(DISTINCT b.id)::int AS total_bookings,
               COALESCE(SUM(CASE WHEN b.status IN ('confirmed','completed') THEN b.total_amount ELSE 0 END),0)::numeric(14,2) AS booking_revenue,
               COUNT(DISTINCT v.id)::int AS visit_requests
        FROM properties p
        LEFT JOIN bookings b ON b.property_id=p.id
        LEFT JOIN visit_requests v ON v.property_id=p.id
        WHERE ${scope.where}`, scope.params),
      query(`SELECT p.id, p.title, COALESCE(p.views_count,0)::int AS views, COALESCE(p.favorites_count,0)::int AS favorites,
                    COUNT(DISTINCT b.id)::int AS bookings,
                    COALESCE(SUM(CASE WHEN b.status IN ('confirmed','completed') THEN b.total_amount ELSE 0 END),0)::numeric(14,2) AS revenue
             FROM properties p LEFT JOIN bookings b ON b.property_id=p.id
             WHERE ${scope.where} GROUP BY p.id ORDER BY revenue DESC, views DESC LIMIT 6`, scope.params),
      query(`SELECT c.name AS city, COUNT(DISTINCT p.id)::int AS properties, COALESCE(SUM(p.views_count),0)::int AS views,
                    COUNT(DISTINCT b.id)::int AS bookings
             FROM properties p LEFT JOIN cities c ON c.id=p.city_id LEFT JOIN bookings b ON b.property_id=p.id
             WHERE ${scope.where} GROUP BY c.name ORDER BY views DESC LIMIT 6`, scope.params),
      query(`SELECT p.id, p.title, p.latitude, p.longitude, COALESCE(p.views_count,0)::int AS views,
                    (COALESCE(p.views_count,0)+COALESCE(p.favorites_count,0)*3+COUNT(DISTINCT b.id)*8)::int AS intensity
             FROM properties p LEFT JOIN bookings b ON b.property_id=p.id
             WHERE p.latitude IS NOT NULL AND p.longitude IS NOT NULL AND ${scope.where}
             GROUP BY p.id ORDER BY intensity DESC LIMIT 30`, scope.params),
    ]);

    const trends = await query(`
      WITH series AS (SELECT generate_series(current_date - 29, current_date, interval '1 day')::date AS day),
      scoped_properties AS (SELECT p.id FROM properties p WHERE ${scope.where})
      SELECT s.day,
             COUNT(DISTINCT b.id)::int AS bookings,
             COALESCE(SUM(CASE WHEN b.status IN ('confirmed','completed') THEN b.total_amount ELSE 0 END),0)::numeric(14,2) AS revenue,
             COUNT(DISTINCT ae.id)::int AS views
      FROM series s
      LEFT JOIN scoped_properties sp ON TRUE
      LEFT JOIN bookings b ON b.property_id=sp.id AND b.created_at::date=s.day
      LEFT JOIN analytics_events ae ON ae.property_id=sp.id AND ae.event_type='property_view' AND ae.created_at::date=s.day
      GROUP BY s.day ORDER BY s.day`, scope.params);

    res.json({ data: {
      overview: overview.rows[0],
      topProperties: top.rows,
      cityStats: cities.rows,
      heatmap: heat.rows,
      trends: trends.rows,
    } });
  } catch (e) { next(e); }
};
