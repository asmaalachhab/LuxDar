'use strict';

const { query } = require('../config/database');
const { HttpError } = require('../middleware/error.middleware');

const baseSelect = `
  SELECT
    p.id, p.title, p.slug, p.description, p.transaction_type, p.property_type,
    p.status, p.price, p.currency, p.surface_m2, p.rooms, p.bedrooms, p.bathrooms,
    p.is_luxury, p.address, p.latitude, p.longitude, p.rating, p.reviews_count,
    p.views_count, p.favorites_count, p.created_at,
    c.name AS city, n.name AS neighborhood,
    (SELECT url FROM property_images i WHERE i.property_id = p.id AND i.is_cover ORDER BY i.position LIMIT 1) AS cover_url
  FROM properties p
  LEFT JOIN cities c        ON c.id = p.city_id
  LEFT JOIN neighborhoods n ON n.id = p.neighborhood_id
`;

exports.list = async (req, res, next) => {
  try {
    const page  = Math.max(parseInt(req.query.page || '1', 10), 1);
    const limit = Math.min(Math.max(parseInt(req.query.limit || '20', 10), 1), 60);
    const offset = (page - 1) * limit;

    const filters = [];
    const params = [];
    const ph = (val) => { params.push(val); return '$' + params.length; };

    if (req.query.city)              filters.push('c.name ILIKE ' + ph('%' + req.query.city + '%'));
    if (req.query.neighborhood)      filters.push('n.name ILIKE ' + ph('%' + req.query.neighborhood + '%'));
    if (req.query.type)              filters.push('p.property_type = ' + ph(req.query.type));
    if (req.query.transaction)       filters.push('p.transaction_type = ' + ph(req.query.transaction));
    if (req.query.minPrice)          filters.push('p.price >= ' + ph(req.query.minPrice));
    if (req.query.maxPrice)          filters.push('p.price <= ' + ph(req.query.maxPrice));
    if (req.query.minSurface)        filters.push('p.surface_m2 >= ' + ph(req.query.minSurface));
    if (req.query.maxSurface)        filters.push('p.surface_m2 <= ' + ph(req.query.maxSurface));
    if (req.query.bedrooms)          filters.push('p.bedrooms >= ' + ph(req.query.bedrooms));
    if (req.query.bathrooms)         filters.push('p.bathrooms >= ' + ph(req.query.bathrooms));
    if (req.query.luxury === 'true') filters.push("p.is_luxury = TRUE");

    if (req.query.q) {
      const p = ph('%' + req.query.q + '%');
      filters.push('(p.title ILIKE ' + p + ' OR p.description ILIKE ' + p + ' OR p.address ILIKE ' + p + ' OR c.name ILIKE ' + p + ' OR n.name ILIKE ' + p + ')');
    }

    if (req.query.address) {
      filters.push('p.address ILIKE ' + ph('%' + req.query.address + '%'));
    }

    if (req.query.features) {
      const codes = String(req.query.features).split(',').map((s) => s.trim()).filter(Boolean);
      if (codes.length) {
        const p = ph(codes);
        filters.push('EXISTS (SELECT 1 FROM property_features pf JOIN features f ON f.id = pf.feature_id WHERE pf.property_id = p.id AND f.code = ANY(' + p + '))');
      }
    }

    if (req.query.lat && req.query.lng) {
      const lat = ph(parseFloat(req.query.lat));
      const lng = ph(parseFloat(req.query.lng));
      const r   = ph(parseFloat(req.query.radiusKm || '10'));
      filters.push('(6371 * acos(GREATEST(LEAST(cos(radians(' + lat + ')) * cos(radians(p.latitude)) * cos(radians(p.longitude) - radians(' + lng + ')) + sin(radians(' + lat + ')) * sin(radians(p.latitude)), 1), -1))) <= ' + r);
    }

    filters.push("p.status = 'available'");

    const where = 'WHERE ' + filters.join(' AND ');
    const sortMap = {
      price_asc:  'p.price ASC',
      price_desc: 'p.price DESC',
      newest:     'p.created_at DESC',
      popular:    'p.views_count DESC',
      nearest:    req.query.lat && req.query.lng
        ? '(6371 * acos(GREATEST(LEAST(cos(radians(' + parseFloat(req.query.lat) + ')) * cos(radians(p.latitude)) * cos(radians(p.longitude) - radians(' + parseFloat(req.query.lng) + ')) + sin(radians(' + parseFloat(req.query.lat) + ')) * sin(radians(p.latitude)), 1), -1))) ASC'
        : 'p.created_at DESC',
    };
    const sort = sortMap[req.query.sort] || 'p.created_at DESC';

    const dataSql  = baseSelect + ' ' + where + ' ORDER BY ' + sort + ' LIMIT ' + limit + ' OFFSET ' + offset;
    const countSql = 'SELECT COUNT(*) FROM properties p LEFT JOIN cities c ON c.id=p.city_id LEFT JOIN neighborhoods n ON n.id=p.neighborhood_id ' + where;

    const [data, count] = await Promise.all([query(dataSql, params), query(countSql, params)]);
    res.json({
      data: data.rows,
      pagination: { page, limit, total: parseInt(count.rows[0].count, 10) },
    });
  } catch (e) { next(e); }
};

exports.featured = async (req, res, next) => {
  try {
    const r = await query(baseSelect + " WHERE p.is_luxury = TRUE AND p.status='available' ORDER BY p.created_at DESC LIMIT 12");
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.popular = async (req, res, next) => {
  try {
    const r = await query(baseSelect + " WHERE p.status='available' ORDER BY p.views_count DESC, p.favorites_count DESC LIMIT 12");
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.recent = async (req, res, next) => {
  try {
    const r = await query(baseSelect + " WHERE p.status='available' ORDER BY p.created_at DESC LIMIT 12");
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.detail = async (req, res, next) => {
  try {
    const r = await query(baseSelect + ' WHERE p.id::text = $1 OR p.slug = $1 LIMIT 1', [req.params.id]);
    if (!r.rows.length) throw new HttpError(404, 'Bien introuvable');
    const property = r.rows[0];

    const [images, features, agent] = await Promise.all([
      query('SELECT id, url, is_cover, position FROM property_images WHERE property_id=$1 ORDER BY position', [property.id]),
      query('SELECT f.code, f.label, f.icon FROM property_features pf JOIN features f ON f.id=pf.feature_id WHERE pf.property_id=$1', [property.id]),
      query('SELECT a.id, a.agency_name, a.bio, a.rating, a.total_reviews, a.is_verified, u.first_name, u.last_name, u.avatar_url, u.email, u.phone FROM properties p JOIN agents a ON a.id = p.agent_id JOIN users u ON u.id = a.user_id WHERE p.id=$1', [property.id]),
    ]);

    query('UPDATE properties SET views_count = views_count + 1 WHERE id=$1', [property.id]).catch(() => {});

    res.json({
      data: Object.assign({}, property, {
        images: images.rows,
        features: features.rows,
        agent: agent.rows[0] || null,
      }),
    });
  } catch (e) { next(e); }
};
