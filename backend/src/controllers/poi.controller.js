'use strict';

const { query } = require('../config/database');

// Distances vers les POIs autour d'un bien (Haversine en SQL)
exports.nearProperty = async (req, res, next) => {
  try {
    const { id } = req.params;
    const types = req.query.types ? String(req.query.types).split(',') : null;
    const radiusKm = parseFloat(req.query.radiusKm || '5');

    const params = [id, radiusKm];
    let typesClause = '';
    if (types) {
      params.push(types);
      typesClause = `AND poi.type = ANY($${params.length}::poi_type[])`;
    }

    const r = await query(`
      WITH p AS (SELECT latitude, longitude FROM properties WHERE id=$1)
      SELECT
        poi.id, poi.type, poi.name, poi.latitude, poi.longitude,
        (6371 * acos(
          GREATEST(LEAST(
            cos(radians(p.latitude)) * cos(radians(poi.latitude)) *
            cos(radians(poi.longitude) - radians(p.longitude)) +
            sin(radians(p.latitude)) * sin(radians(poi.latitude))
          , 1), -1)
        )) AS distance_km
      FROM points_of_interest poi, p
      WHERE 1=1 ${typesClause}
      ORDER BY distance_km ASC
      LIMIT 50`, params);
    res.json({ data: r.rows.filter((row) => row.distance_km <= radiusKm) });
  } catch (e) { next(e); }
};

exports.nearby = async (req, res, next) => {
  try {
    const lat = parseFloat(req.query.lat);
    const lng = parseFloat(req.query.lng);
    const radiusKm = parseFloat(req.query.radiusKm || '5');
    if (Number.isNaN(lat) || Number.isNaN(lng)) {
      return res.status(400).json({ message: 'lat et lng requis' });
    }
    const types = req.query.types ? String(req.query.types).split(',') : null;
    const params = [lat, lng, radiusKm];
    let typesClause = '';
    if (types) {
      params.push(types);
      typesClause = `AND type = ANY($${params.length}::poi_type[])`;
    }
    const r = await query(`
      SELECT id, type, name, latitude, longitude,
        (6371 * acos(
          GREATEST(LEAST(
            cos(radians($1)) * cos(radians(latitude)) *
            cos(radians(longitude) - radians($2)) +
            sin(radians($1)) * sin(radians(latitude))
          , 1), -1)
        )) AS distance_km
      FROM points_of_interest
      WHERE 1=1 ${typesClause}
      ORDER BY distance_km ASC
      LIMIT 50`, params);
    res.json({ data: r.rows.filter((row) => row.distance_km <= radiusKm) });
  } catch (e) { next(e); }
};
