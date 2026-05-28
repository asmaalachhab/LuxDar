'use strict';

const { query } = require('../config/database');

exports.list = async (req, res, next) => {
  try {
    const r = await query(`
      SELECT c.id, c.name, c.region, c.latitude, c.longitude, c.is_popular,
             (SELECT COUNT(*) FROM properties p WHERE p.city_id = c.id AND p.status='available') AS properties_count
      FROM cities c
      ORDER BY c.is_popular DESC, c.name ASC
    `);
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.popular = async (req, res, next) => {
  try {
    const r = await query(`
      SELECT c.id, c.name, c.region, c.latitude, c.longitude,
             (SELECT url FROM property_images i
                JOIN properties p ON p.id = i.property_id
                WHERE p.city_id = c.id AND i.is_cover LIMIT 1) AS cover_url,
             (SELECT COUNT(*) FROM properties p WHERE p.city_id = c.id AND p.status='available') AS properties_count
      FROM cities c WHERE c.is_popular = TRUE ORDER BY c.name
    `);
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};
