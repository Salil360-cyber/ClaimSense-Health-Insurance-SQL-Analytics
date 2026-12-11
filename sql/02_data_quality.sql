-- ClaimSense | 02_data_quality.sql

-- Q2.1 Row counts
SELECT 'members' AS table_name, COUNT(*) AS row_count FROM members
UNION ALL SELECT 'policies', COUNT(*) FROM policies
UNION ALL SELECT 'premium_payments', COUNT(*) FROM premium_payments
UNION ALL SELECT 'hospitals', COUNT(*) FROM hospitals
UNION ALL SELECT 'diagnoses', COUNT(*) FROM diagnoses
UNION ALL SELECT 'claims', COUNT(*) FROM claims
UNION ALL SELECT 'claim_status_log', COUNT(*) FROM claim_status_log
UNION ALL SELECT 'claims_raw_dec2025', COUNT(*) FROM claims_raw_dec2025;

-- Q2.2 Date range of claims
SELECT MIN(admission_date) AS first_admission, MAX(admission_date) AS last_admission, COUNT(DISTINCT member_id) AS members_with_claims FROM claims;

-- Q2.3 Nulls by status
SELECT claim_status, COUNT(*) AS claims, COUNT(approved_amount) AS has_approved_amount, COUNT(decided_at) AS has_decision
FROM claims GROUP BY claim_status ORDER BY claims DESC;

-- Q2.4 Log rows whose claim is missing
SELECT COUNT(DISTINCT l.claim_id) AS claims_missing
FROM claim_status_log l LEFT JOIN claims c ON c.claim_id = l.claim_id
WHERE c.claim_id IS NULL;

-- Q2.5 Sanity checks
SELECT
  COUNT(*) FILTER (WHERE approved_amount > claimed_amount) AS approved_more_than_claimed,
  COUNT(*) FILTER (WHERE discharge_date < admission_date)  AS discharge_before_admission,
  COUNT(*) FILTER (WHERE decided_at < submitted_at)         AS decided_before_submitted
FROM claims;
