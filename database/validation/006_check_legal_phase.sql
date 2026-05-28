-- Validation rapide Phase legale.
SELECT 'documents_legal_columns' AS check_name,
       COUNT(*) >= 7 AS ok
FROM information_schema.columns
WHERE table_name='documents'
  AND column_name IN ('status','verified_at','verified_by','signature_hash','verification_code','qr_url','metadata');

SELECT 'kyc_requests_table' AS check_name,
       EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name='kyc_requests') AS ok;

SELECT 'contract_signatures_table' AS check_name,
       EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name='contract_signatures') AS ok;
