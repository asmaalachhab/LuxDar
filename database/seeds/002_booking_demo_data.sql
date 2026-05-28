-- =====================================================================
-- LuxDar — Seed complément réservation Maroc
-- Ajoute disponibilités et configuration courte durée sans recréer la base.
-- Idempotent.
-- =====================================================================

INSERT INTO short_rental_config(property_id, min_nights, max_nights, cleaning_fee, service_fee_pct, instant_book, demand_book, weekend_multiplier, max_guests)
SELECT p.id,
       CASE WHEN p.property_type='villa' THEN 2 ELSE 1 END,
       60,
       CASE WHEN p.property_type='villa' THEN 450 ELSE 200 END,
       5.00,
       CASE WHEN p.transaction_type='short_rental' THEN TRUE ELSE FALSE END,
       TRUE,
       1.15,
       GREATEST(COALESCE(p.bedrooms, 1) * 2, 2)
FROM properties p
WHERE p.transaction_type='short_rental'
ON CONFLICT (property_id) DO UPDATE SET
  min_nights=EXCLUDED.min_nights,
  max_nights=EXCLUDED.max_nights,
  cleaning_fee=EXCLUDED.cleaning_fee,
  service_fee_pct=EXCLUDED.service_fee_pct,
  instant_book=EXCLUDED.instant_book,
  demand_book=EXCLUDED.demand_book,
  weekend_multiplier=EXCLUDED.weekend_multiplier,
  max_guests=EXCLUDED.max_guests;

INSERT INTO availability(property_id, date, is_available, nightly_price)
SELECT p.id,
       d::date,
       TRUE,
       CASE
         WHEN EXTRACT(ISODOW FROM d::date) IN (5,6) THEN ROUND(p.price * 1.15, 2)
         ELSE p.price
       END
FROM properties p
CROSS JOIN generate_series(CURRENT_DATE, CURRENT_DATE + INTERVAL '89 days', INTERVAL '1 day') d
WHERE p.transaction_type='short_rental'
ON CONFLICT (property_id, date) DO UPDATE SET
  nightly_price=EXCLUDED.nightly_price;

-- Bloque quelques jours de démonstration sur des biens courte durée.
UPDATE availability a
SET is_available=false
WHERE a.property_id IN (
  SELECT id FROM properties WHERE transaction_type='short_rental' ORDER BY created_at LIMIT 3
)
AND a.date BETWEEN CURRENT_DATE + INTERVAL '12 days' AND CURRENT_DATE + INTERVAL '14 days';
