-- Validation réservation Phase 2
SELECT 'short_rental_config' AS check_name, COUNT(*) AS total FROM short_rental_config;
SELECT 'availability_future' AS check_name, COUNT(*) AS total FROM availability WHERE date >= CURRENT_DATE;
SELECT 'booking_relations_ok' AS check_name, COUNT(*) AS total
FROM bookings b
JOIN properties p ON p.id=b.property_id
JOIN users u ON u.id=b.client_id;
SELECT 'visit_appointments_ok' AS check_name, COUNT(*) AS total
FROM agent_appointments aa
JOIN visit_requests v ON v.id=aa.visit_id;
