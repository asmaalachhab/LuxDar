-- Validation paiement LuxDar
SELECT 'payments_count' AS check_name, COUNT(*) AS value FROM payments;
SELECT 'invoices_count' AS check_name, COUNT(*) AS value FROM invoices;
SELECT 'successful_without_invoice' AS check_name, COUNT(*) AS value
FROM payments p
LEFT JOIN invoices i ON i.payment_id = p.id
WHERE p.status='succeeded' AND i.id IS NULL;
SELECT 'duplicate_success_booking' AS check_name, booking_id, COUNT(*) AS value
FROM payments
WHERE status='succeeded' AND booking_id IS NOT NULL
GROUP BY booking_id HAVING COUNT(*) > 1;
