-- Validation analytics LuxDar
SELECT 'analytics_events' AS check_name, COUNT(*) AS total FROM analytics_events;
SELECT 'properties_with_geo' AS check_name, COUNT(*) AS total FROM properties WHERE latitude IS NOT NULL AND longitude IS NOT NULL;
SELECT 'trend_rows_30_days' AS check_name, COUNT(*) AS total
FROM generate_series(current_date - 29, current_date, interval '1 day') AS day;
SELECT 'city_stats' AS check_name, COUNT(*) AS total
FROM properties p LEFT JOIN cities c ON c.id = p.city_id GROUP BY c.name LIMIT 1;
