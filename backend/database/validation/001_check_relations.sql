-- =====================================================================
-- LuxDar — Validation SQL
-- À exécuter après migrations + seeds pour contrôler relations et requêtes.
-- =====================================================================

-- Comptages principaux
SELECT 'users' AS table_name, COUNT(*) AS total FROM users
UNION ALL SELECT 'agents', COUNT(*) FROM agents
UNION ALL SELECT 'cities', COUNT(*) FROM cities
UNION ALL SELECT 'neighborhoods', COUNT(*) FROM neighborhoods
UNION ALL SELECT 'properties', COUNT(*) FROM properties
UNION ALL SELECT 'bookings', COUNT(*) FROM bookings
UNION ALL SELECT 'favorites', COUNT(*) FROM favorites
UNION ALL SELECT 'conversations', COUNT(*) FROM conversations
UNION ALL SELECT 'messages', COUNT(*) FROM messages
UNION ALL SELECT 'reviews', COUNT(*) FROM reviews;

-- Relations agents -> users
SELECT a.agency_name, u.email, u.role, a.is_verified
FROM agents a
JOIN users u ON u.id = a.user_id
ORDER BY a.created_at DESC
LIMIT 10;

-- Requête API type: biens disponibles avec ville/quartier/agent
SELECT p.slug, p.title, p.transaction_type, p.property_type, p.price, c.name AS city, n.name AS neighborhood, au.email AS agent_email
FROM properties p
LEFT JOIN cities c ON c.id = p.city_id
LEFT JOIN neighborhoods n ON n.id = p.neighborhood_id
LEFT JOIN agents a ON a.id = p.agent_id
LEFT JOIN users au ON au.id = a.user_id
WHERE p.status = 'available'
ORDER BY p.published_at DESC NULLS LAST, p.created_at DESC
LIMIT 20;

-- Réservations valides
SELECT b.id, u.email AS client_email, p.slug, b.check_in, b.check_out, b.nights, b.total_amount, b.status
FROM bookings b
JOIN users u ON u.id = b.client_id
JOIN properties p ON p.id = b.property_id
ORDER BY b.created_at DESC
LIMIT 20;

-- Favoris + avis + messages
SELECT u.email AS client_email, COUNT(f.property_id) AS favorites_count
FROM users u
LEFT JOIN favorites f ON f.user_id = u.id
GROUP BY u.email
ORDER BY favorites_count DESC, u.email;

SELECT p.slug, ROUND(AVG(r.rating)::numeric, 2) AS avg_rating, COUNT(r.id) AS reviews_count
FROM properties p
LEFT JOIN reviews r ON r.property_id = p.id
GROUP BY p.slug
ORDER BY reviews_count DESC, p.slug;

SELECT conv.id, client.email AS client_email, agent.email AS agent_email, p.slug, COUNT(m.id) AS messages_count
FROM conversations conv
JOIN users client ON client.id = conv.client_id
JOIN users agent ON agent.id = conv.agent_id
LEFT JOIN properties p ON p.id = conv.property_id
LEFT JOIN messages m ON m.conversation_id = conv.id
GROUP BY conv.id, client.email, agent.email, p.slug
ORDER BY messages_count DESC;
