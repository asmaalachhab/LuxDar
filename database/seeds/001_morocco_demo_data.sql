-- =====================================================================
-- LuxDar — Seed Maroc démo
-- Ajoute données réalistes sans supprimer les données existantes.
-- Données: utilisateurs, agents, propriétés, réservations, favoris,
-- conversations/messages, avis, images et équipements.
-- Idempotent: basé sur emails/slugs/codes uniques.
-- =====================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

WITH seed_users AS (
  SELECT * FROM (VALUES
    ('admin@luxdar.ma',  'Admin',  'LuxDar', 'admin'::user_role,  '+212600000001'),
    ('client@luxdar.ma', 'Youssef','Benali', 'client'::user_role, '+212600000002'),
    ('owner@luxdar.ma', 'Propriétaire', 'Maroc', 'owner'::user_role, '+212600000004'),
    ('sara.client@luxdar.ma', 'Sara', 'El Amrani', 'client'::user_role, '+212600000003'),
    ('agent@luxdar.ma', 'Agent', 'Principal', 'agent'::user_role, '+212600000010'),
    ('agent.casablanca@luxdar.ma', 'Nadia', 'Berrada', 'agent'::user_role, '+212600000011'),
    ('agent.marrakech@luxdar.ma', 'Karim', 'El Fassi', 'agent'::user_role, '+212600000012'),
    ('agent.tanger@luxdar.ma', 'Imane', 'Rami', 'agent'::user_role, '+212600000013')
  ) AS u(email, first_name, last_name, role, phone)
)
INSERT INTO users(email, first_name, last_name, role, phone, password_hash, email_verified, phone_verified, is_active, language)
SELECT email, first_name, last_name, role, phone,
       crypt('123456', gen_salt('bf')),
       TRUE, TRUE, TRUE, 'fr'
FROM seed_users
ON CONFLICT (email) DO UPDATE SET
  first_name = EXCLUDED.first_name,
  last_name = EXCLUDED.last_name,
  role = EXCLUDED.role,
  email_verified = TRUE,
  phone_verified = TRUE,
  is_active = TRUE;

INSERT INTO cities(name, region, latitude, longitude, is_popular, cover_url) VALUES
  ('Casablanca', 'Casablanca-Settat', 33.5731, -7.5898, TRUE, 'https://images.unsplash.com/photo-1577147443647-81856d5151af?w=1600'),
  ('Rabat', 'Rabat-Salé-Kénitra', 34.0209, -6.8416, TRUE, 'https://images.unsplash.com/photo-1548013146-72479768bada?w=1600'),
  ('Marrakech', 'Marrakech-Safi', 31.6295, -7.9811, TRUE, 'https://images.unsplash.com/photo-1597212618440-806262de4f6b?w=1600'),
  ('Tanger', 'Tanger-Tétouan-Al Hoceïma', 35.7595, -5.8340, TRUE, 'https://images.unsplash.com/photo-1553603227-2358aabe821e?w=1600'),
  ('Agadir', 'Souss-Massa', 30.4278, -9.5981, TRUE, 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?w=1600')
ON CONFLICT (name) DO UPDATE SET
  region = EXCLUDED.region,
  latitude = EXCLUDED.latitude,
  longitude = EXCLUDED.longitude,
  is_popular = EXCLUDED.is_popular,
  cover_url = COALESCE(cities.cover_url, EXCLUDED.cover_url);

INSERT INTO neighborhoods(city_id, name, latitude, longitude)
SELECT c.id, n.name, n.latitude, n.longitude
FROM cities c
JOIN (VALUES
  ('Casablanca','Anfa',33.5986,-7.6426), ('Casablanca','Maarif',33.5867,-7.6379), ('Casablanca','Ain Diab',33.5948,-7.6897),
  ('Rabat','Agdal',34.0004,-6.8498), ('Rabat','Hay Riad',33.9570,-6.8682), ('Rabat','Souissi',33.9895,-6.8227),
  ('Marrakech','Hivernage',31.6210,-8.0107), ('Marrakech','Palmeraie',31.6692,-7.9595), ('Marrakech','Guéliz',31.6355,-8.0101),
  ('Tanger','Malabata',35.7762,-5.7842), ('Tanger','Marshan',35.7884,-5.8248),
  ('Agadir','Founty',30.3978,-9.5963), ('Agadir','Sonaba',30.3918,-9.5946)
) AS n(city_name, name, latitude, longitude) ON n.city_name = c.name
ON CONFLICT (city_id, name) DO UPDATE SET
  latitude = EXCLUDED.latitude,
  longitude = EXCLUDED.longitude;

INSERT INTO features(code, label, icon) VALUES
  ('wifi','Wi-Fi','wifi'), ('parking','Parking','local_parking'), ('pool','Piscine','pool'),
  ('ac','Climatisation','ac_unit'), ('security','Sécurité 24/7','security'), ('sea_view','Vue mer','waves'),
  ('terrace','Terrasse','deck'), ('furnished','Meublé','chair'), ('concierge','Conciergerie','support_agent')
ON CONFLICT (code) DO UPDATE SET label = EXCLUDED.label, icon = EXCLUDED.icon;

INSERT INTO agents(user_id, agency_name, bio, rating, total_reviews, is_verified, license_number)
SELECT u.id,
       CASE
         WHEN u.email LIKE '%casablanca%' THEN 'LuxDar Casablanca Prestige'
         WHEN u.email LIKE '%marrakech%' THEN 'LuxDar Marrakech Palmeraie'
         WHEN u.email LIKE '%agent@luxdar.ma%' THEN 'LuxDar Agence Centrale'
         ELSE 'LuxDar Tanger Marina'
       END,
       'Agent immobilier spécialisé dans les biens premium au Maroc.',
       4.7, 24, TRUE,
       'LUX-' || upper(substr(md5(u.email), 1, 8))
FROM users u
WHERE u.email IN ('agent@luxdar.ma', 'agent.casablanca@luxdar.ma','agent.marrakech@luxdar.ma','agent.tanger@luxdar.ma')
ON CONFLICT (user_id) DO UPDATE SET
  agency_name = EXCLUDED.agency_name,
  bio = EXCLUDED.bio,
  is_verified = TRUE;

WITH p AS (
  SELECT * FROM (VALUES
    ('villa-anfa-piscine-casablanca', 'Villa moderne avec piscine à Anfa', 'Villa haut standing avec jardin, piscine privée et sécurité 24/7.', 'sale'::transaction_type, 'villa'::property_type, 8500000::numeric, 420, 7, 5, 4, 'Casablanca', 'Anfa', 'agent.casablanca@luxdar.ma', 33.5968, -7.6460, TRUE),
    ('appartement-maarif-longue-duree', 'Appartement premium au Maarif', 'Appartement lumineux, meublé, proche commerces et tramway.', 'long_rental'::transaction_type, 'apartment'::property_type, 14500::numeric, 128, 4, 3, 2, 'Casablanca', 'Maarif', 'agent.casablanca@luxdar.ma', 33.5869, -7.6361, TRUE),
    ('riad-hivernage-marrakech-courte-duree', 'Riad de charme à Hivernage', 'Riad rénové avec patio, terrasse et service conciergerie.', 'short_rental'::transaction_type, 'riad'::property_type, 1800::numeric, 260, 6, 4, 4, 'Marrakech', 'Hivernage', 'agent.marrakech@luxdar.ma', 31.6219, -8.0088, TRUE),
    ('villa-palmeraie-marrakech-luxe', 'Villa luxe Palmeraie Marrakech', 'Villa premium avec grand jardin, piscine et vue sur l’Atlas.', 'sale'::transaction_type, 'villa'::property_type, 12000000::numeric, 610, 8, 6, 5, 'Marrakech', 'Palmeraie', 'agent.marrakech@luxdar.ma', 31.6698, -7.9567, TRUE),
    ('appartement-malabata-vue-mer', 'Appartement vue mer à Malabata', 'Appartement familial face à la mer, résidence sécurisée.', 'long_rental'::transaction_type, 'apartment'::property_type, 11000::numeric, 115, 4, 3, 2, 'Tanger', 'Malabata', 'agent.tanger@luxdar.ma', 35.7752, -5.7860, FALSE),
    ('studio-founty-agadir-courte-duree', 'Studio meublé à Founty Agadir', 'Studio moderne pour location courte durée, proche plage.', 'short_rental'::transaction_type, 'studio'::property_type, 650::numeric, 48, 2, 1, 1, 'Agadir', 'Founty', 'agent.tanger@luxdar.ma', 30.3985, -9.5970, FALSE)
  ) AS x(slug,title,description,transaction_type,property_type,price,surface_m2,rooms,bedrooms,bathrooms,city_name,neighborhood_name,agent_email,latitude,longitude,is_luxury)
)
INSERT INTO properties(agent_id, owner_id, title, slug, description, transaction_type, property_type, status, price, currency, surface_m2, rooms, bedrooms, bathrooms, is_furnished, is_luxury, city_id, neighborhood_id, address, latitude, longitude, published_at)
SELECT a.id, u.id, p.title, p.slug, p.description, p.transaction_type, p.property_type, 'available'::property_status, p.price, 'MAD', p.surface_m2, p.rooms, p.bedrooms, p.bathrooms,
       TRUE, p.is_luxury, c.id, n.id, n.name || ', ' || c.name, p.latitude, p.longitude, now()
FROM p
JOIN users u ON u.email = p.agent_email
JOIN agents a ON a.user_id = u.id
JOIN cities c ON c.name = p.city_name
JOIN neighborhoods n ON n.city_id = c.id AND n.name = p.neighborhood_name
ON CONFLICT (slug) DO UPDATE SET
  title = EXCLUDED.title,
  description = EXCLUDED.description,
  status = 'available',
  price = EXCLUDED.price,
  updated_at = now();

INSERT INTO property_images(property_id, url, is_cover, position)
SELECT pr.id, img.url, img.position = 0, img.position
FROM properties pr
JOIN (VALUES
  ('villa-anfa-piscine-casablanca','https://images.unsplash.com/photo-1613977257363-707ba9348227?w=1600',0),
  ('villa-anfa-piscine-casablanca','https://images.unsplash.com/photo-1600596542815-ffad4c1539a9?w=1600',1),
  ('appartement-maarif-longue-duree','https://images.unsplash.com/photo-1522708323590-d24dbb6b0267?w=1600',0),
  ('riad-hivernage-marrakech-courte-duree','https://images.unsplash.com/photo-1597212618440-806262de4f6b?w=1600',0),
  ('villa-palmeraie-marrakech-luxe','https://images.unsplash.com/photo-1600047509807-ba8f99d2cdde?w=1600',0),
  ('appartement-malabata-vue-mer','https://images.unsplash.com/photo-1560448204-e02f11c3d0e2?w=1600',0),
  ('studio-founty-agadir-courte-duree','https://images.unsplash.com/photo-1554995207-c18c203602cb?w=1600',0)
) AS img(slug, url, position) ON img.slug = pr.slug
WHERE NOT EXISTS (
  SELECT 1 FROM property_images pi WHERE pi.property_id = pr.id AND pi.url = img.url
);

INSERT INTO property_features(property_id, feature_id)
SELECT pr.id, f.id
FROM properties pr
JOIN features f ON f.code IN ('wifi','parking','ac','security','furnished')
WHERE pr.slug IN ('villa-anfa-piscine-casablanca','appartement-maarif-longue-duree','riad-hivernage-marrakech-courte-duree','villa-palmeraie-marrakech-luxe','appartement-malabata-vue-mer','studio-founty-agadir-courte-duree')
ON CONFLICT DO NOTHING;

INSERT INTO property_features(property_id, feature_id)
SELECT pr.id, f.id
FROM properties pr
JOIN features f ON f.code IN ('pool','terrace','concierge')
WHERE pr.slug IN ('villa-anfa-piscine-casablanca','riad-hivernage-marrakech-courte-duree','villa-palmeraie-marrakech-luxe')
ON CONFLICT DO NOTHING;

INSERT INTO favorite_lists(user_id, name, is_default)
SELECT u.id, 'Mes favoris', TRUE
FROM users u
WHERE u.email IN ('client@luxdar.ma','sara.client@luxdar.ma')
ON CONFLICT (user_id, name) DO UPDATE SET is_default = TRUE;

INSERT INTO favorites(user_id, property_id, list_id)
SELECT u.id, pr.id, fl.id
FROM users u
JOIN favorite_lists fl ON fl.user_id = u.id AND fl.is_default = TRUE
JOIN properties pr ON pr.slug IN ('villa-anfa-piscine-casablanca','riad-hivernage-marrakech-courte-duree','appartement-malabata-vue-mer')
WHERE u.email = 'client@luxdar.ma'
ON CONFLICT DO NOTHING;

INSERT INTO bookings(property_id, client_id, check_in, check_out, guests, total_amount, status, notes)
SELECT pr.id, u.id, current_date + 10, current_date + 14, 2, pr.price * 4, 'confirmed'::booking_status, 'Réservation démo confirmée'
FROM properties pr
JOIN users u ON u.email = 'client@luxdar.ma'
WHERE pr.slug = 'riad-hivernage-marrakech-courte-duree'
  AND NOT EXISTS (SELECT 1 FROM bookings b WHERE b.property_id = pr.id AND b.client_id = u.id AND b.check_in = current_date + 10);

INSERT INTO bookings(property_id, client_id, check_in, check_out, guests, total_amount, status, notes)
SELECT pr.id, u.id, current_date + 20, current_date + 23, 1, pr.price * 3, 'pending'::booking_status, 'Demande réservation démo'
FROM properties pr
JOIN users u ON u.email = 'sara.client@luxdar.ma'
WHERE pr.slug = 'studio-founty-agadir-courte-duree'
  AND NOT EXISTS (SELECT 1 FROM bookings b WHERE b.property_id = pr.id AND b.client_id = u.id AND b.check_in = current_date + 20);

INSERT INTO conversations(property_id, client_id, agent_id)
SELECT pr.id, client.id, agent_user.id
FROM properties pr
JOIN users client ON client.email = 'client@luxdar.ma'
JOIN agents a ON a.id = pr.agent_id
JOIN users agent_user ON agent_user.id = a.user_id
WHERE pr.slug = 'villa-anfa-piscine-casablanca'
ON CONFLICT (property_id, client_id, agent_id) DO NOTHING;

INSERT INTO messages(conversation_id, sender_id, body)
SELECT conv.id, client.id, 'Bonjour, la villa à Anfa est-elle disponible pour une visite cette semaine ?'
FROM conversations conv
JOIN users client ON client.id = conv.client_id
JOIN properties pr ON pr.id = conv.property_id
WHERE pr.slug = 'villa-anfa-piscine-casablanca'
  AND NOT EXISTS (SELECT 1 FROM messages m WHERE m.conversation_id = conv.id AND m.body LIKE 'Bonjour, la villa à Anfa%');

INSERT INTO messages(conversation_id, sender_id, body)
SELECT conv.id, agent.id, 'Bonjour, oui elle est disponible. Je peux vous proposer mercredi à 16h.'
FROM conversations conv
JOIN users agent ON agent.id = conv.agent_id
JOIN properties pr ON pr.id = conv.property_id
WHERE pr.slug = 'villa-anfa-piscine-casablanca'
  AND NOT EXISTS (SELECT 1 FROM messages m WHERE m.conversation_id = conv.id AND m.body LIKE 'Bonjour, oui elle est disponible%');

INSERT INTO reviews(property_id, author_id, rating, cleanliness, location, communication, value, comment)
SELECT pr.id, u.id, 4.8, 5, 5, 4.5, 4.5, 'Excellent bien, emplacement parfait et agent très réactif.'
FROM properties pr
JOIN users u ON u.email = 'client@luxdar.ma'
WHERE pr.slug = 'riad-hivernage-marrakech-courte-duree'
ON CONFLICT (property_id, author_id) DO UPDATE SET
  rating = EXCLUDED.rating,
  comment = EXCLUDED.comment;

UPDATE properties p
SET favorites_count = COALESCE(x.cnt, 0)
FROM (SELECT property_id, COUNT(*)::int cnt FROM favorites GROUP BY property_id) x
WHERE p.id = x.property_id;

UPDATE properties p
SET reviews_count = COALESCE(x.cnt, 0), rating = COALESCE(x.avg_rating, 0)
FROM (SELECT property_id, COUNT(*)::int cnt, ROUND(AVG(rating)::numeric, 2) avg_rating FROM reviews GROUP BY property_id) x
WHERE p.id = x.property_id;
